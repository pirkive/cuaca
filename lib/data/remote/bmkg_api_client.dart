import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../core/constants/weather_codes.dart';
import '../../core/error/app_error.dart';

typedef JsonMap = Map<String, dynamic>;

class BmkgApiClient {
  final Dio _dio;
  final bool useMock;
  final Map<String, Future<String>> _inFlightRequests = {};

  BmkgApiClient({
    Dio? dio,
    this.useMock = const bool.fromEnvironment('USE_MOCK', defaultValue: false),
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: AppConstants.dioConnectTimeout,
               receiveTimeout: AppConstants.dioReceiveTimeout,
               headers: {
                 'User-Agent': 'CuacaBMKG-MahasiswaUNSRI/1.1.0 (Android)',
                 'Accept': 'application/json',
               },
             ),
           );

  /// Mengambil JSON mentah prakiraan cuaca berdasarkan kode adm4
  Future<String> fetchWeatherRawJson(String adm4) {
    final key = 'weather_$adm4';
    if (_inFlightRequests.containsKey(key)) {
      return _inFlightRequests[key]!;
    }

    final future = _executeWeatherFetch(adm4).whenComplete(() {
      _inFlightRequests.remove(key);
    });
    _inFlightRequests[key] = future;
    return future;
  }

  Future<String> _executeWeatherFetch(String adm4) async {
    if (useMock) {
      return rootBundle.loadString('assets/mocks/weather_mock.json');
    }

    final url =
        'https://api.bmkg.go.id/publik/prakiraan-cuaca?adm4=${Uri.encodeComponent(adm4)}';

    const retryDelays = [Duration(seconds: 1), Duration(seconds: 3)];

    for (int attempt = 0; attempt <= retryDelays.length; attempt++) {
      try {
        final response = await _dio.get<dynamic>(url);
        final statusCode = response.statusCode ?? 200;

        if (statusCode == 200 && response.data != null) {
          if (response.data is String) {
            return response.data as String;
          }
          return jsonEncode(response.data);
        }

        if (statusCode == 404) {
          throw AppError.notFound();
        }
        if (statusCode == 429) {
          final retryHeader = response.headers.value('retry-after');
          final seconds = int.tryParse(retryHeader ?? '');
          throw AppError.rateLimited(
            retryAfter: seconds != null ? Duration(seconds: seconds) : null,
          );
        }
        if (statusCode >= 500) {
          throw AppError.server(statusCode);
        }
        throw AppError.invalidData();
      } on DioException catch (e) {
        final mappedError = _mapDioException(e);
        final shouldRetry =
            (mappedError.type == AppErrorType.network ||
                mappedError.type == AppErrorType.timeout ||
                mappedError.type == AppErrorType.server) &&
            attempt < retryDelays.length;

        if (!shouldRetry) {
          throw mappedError;
        }
        await Future<void>.delayed(retryDelays[attempt]);
      } on AppError {
        rethrow;
      } catch (e) {
        throw AppError.invalidData(e);
      }
    }

    throw AppError.network();
  }

  /// Untuk tombol "Uji Koneksi BMKG" di halaman Pengaturan Figma
  Future<({bool isConnected, int latencyMs, String message})>
  pingBmkgServer() async {
    final stopwatch = Stopwatch()..start();
    try {
      const testUrl =
          'https://api.bmkg.go.id/publik/prakiraan-cuaca?adm4=16.71.04.1003';
      final response = await _dio.get<dynamic>(
        testUrl,
        options: Options(
          receiveTimeout: const Duration(seconds: 6),
          sendTimeout: const Duration(seconds: 6),
        ),
      );
      stopwatch.stop();
      if (response.statusCode == 200) {
        return (
          isConnected: true,
          latencyMs: stopwatch.elapsedMilliseconds,
          message:
              'Terhubung ke server BMKG (${stopwatch.elapsedMilliseconds} ms)',
        );
      }
      return (
        isConnected: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        message: 'Server BMKG merespons kode ${response.statusCode}',
      );
    } on DioException catch (e) {
      stopwatch.stop();
      final err = _mapDioException(e);
      return (
        isConnected: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        message: err.message,
      );
    }
  }

  AppError _mapDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return AppError.timeout(e);
    }

    final statusCode = e.response?.statusCode;
    if (statusCode == 404) {
      return AppError.notFound();
    }
    if (statusCode == 429) {
      return AppError.rateLimited();
    }
    if (statusCode != null && statusCode >= 500) {
      return AppError.server(statusCode, e);
    }
    if (e.type == DioExceptionType.connectionError || statusCode == null) {
      return AppError.network(e);
    }
    return AppError.invalidData(e);
  }
}
