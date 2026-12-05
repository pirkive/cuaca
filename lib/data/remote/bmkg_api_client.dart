import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../core/constants/weather_codes.dart';
import '../../core/error/app_error.dart';

typedef JsonMap = Map<String, dynamic>;
typedef ConnectivityChecker = Future<bool> Function();
typedef BmkgPingResult = ({bool isConnected, int latencyMs, String message});

class BmkgApiClient {
  final Dio _dio;
  final bool useMock;
  final ConnectivityChecker _connectivityChecker;
  final Duration _fetchOverallTimeout;
  final Map<String, Future<String>> _inFlightRequests = {};

  BmkgApiClient({
    Dio? dio,
    this.useMock = const bool.fromEnvironment('USE_MOCK', defaultValue: false),
    ConnectivityChecker? connectivityChecker,
    Duration? fetchOverallTimeout,
  }) : _dio = dio ?? _createDefaultDio(),
       _connectivityChecker =
           connectivityChecker ?? _defaultConnectivityChecker,
       _fetchOverallTimeout =
           fetchOverallTimeout ?? AppConstants.bmkgFetchOverallTimeout;

  static Dio _createDefaultDio() {
    return Dio(
      BaseOptions(
        connectTimeout: AppConstants.dioConnectTimeout,
        sendTimeout: AppConstants.dioSendTimeout,
        receiveTimeout: AppConstants.dioReceiveTimeout,
        responseType: ResponseType.plain,
        headers: {
          'User-Agent': 'CuacaBMKG-MahasiswaUNSRI/1.1.0 (Android)',
          'Accept': 'application/json',
        },
      ),
    );
  }

  static Future<bool> _defaultConnectivityChecker() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.isEmpty) return false;
      return results.any((result) => result != ConnectivityResult.none);
    } catch (_) {
      // Pada lingkungan test atau platform tanpa plugin connectivity,
      // tetap lanjutkan request HTTP agar Dio yang menentukan konektivitas.
      return true;
    }
  }

  /// Mengecek apakah perangkat memiliki antarmuka jaringan aktif (Wi-Fi/Seluler).
  Future<bool> hasInternetConnection() => _connectivityChecker();

  /// Mengambil JSON mentah prakiraan cuaca berdasarkan kode adm4.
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

    // Fast-fail jika perangkat jelas tidak terhubung ke jaringan apa pun
    final isOnline = await _connectivityChecker();
    if (!isOnline) {
      throw AppError.network();
    }

    try {
      return await _performWeatherFetchWithRetry(adm4).timeout(
        _fetchOverallTimeout,
        onTimeout: () => throw AppError.timeout(),
      );
    } on TimeoutException catch (e) {
      throw AppError.timeout(e);
    }
  }

  Future<String> _performWeatherFetchWithRetry(String adm4) async {
    final url =
        'https://api.bmkg.go.id/publik/prakiraan-cuaca?adm4=${Uri.encodeComponent(adm4)}';

    // Maksimal 1 kali retry cepat untuk gangguan jaringan/5xx sementara;
    // jangan ulangi jika sudah timeout agar layar tidak macet menunggu lama.
    const maxAttempts = 2;
    const retryDelay = Duration(milliseconds: 700);
    final totalWatch = Stopwatch()..start();

    for (int attempt = 0; attempt < maxAttempts; attempt++) {
      try {
        final response = await _dio.get<dynamic>(url);
        final statusCode = response.statusCode ?? 200;

        if (statusCode == 200 && response.data != null) {
          final rawPayload = _extractJsonString(response.data);
          if (_isValidJsonPayload(rawPayload)) {
            return rawPayload;
          }
          throw AppError.invalidData();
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
        final isTransient =
            mappedError.type == AppErrorType.network ||
            mappedError.type == AppErrorType.server;
        final canRetry =
            isTransient &&
            attempt + 1 < maxAttempts &&
            totalWatch.elapsed < const Duration(seconds: 6);

        if (!canRetry) {
          throw mappedError;
        }
        await Future<void>.delayed(retryDelay);
      } on AppError catch (e) {
        final canRetry =
            e.type == AppErrorType.server &&
            attempt + 1 < maxAttempts &&
            totalWatch.elapsed < const Duration(seconds: 6);
        if (!canRetry) {
          rethrow;
        }
        await Future<void>.delayed(retryDelay);
      } catch (e) {
        throw AppError.invalidData(e);
      }
    }

    throw AppError.network();
  }

  /// Ping langsung ke server terbuka BMKG (api.bmkg.go.id) dan ukur waktu respons.
  Future<BmkgPingResult> pingBmkgServer({String adm4 = '16.71.04.1003'}) async {
    final stopwatch = Stopwatch()..start();

    final isOnline = await _connectivityChecker();
    if (!isOnline) {
      stopwatch.stop();
      return (
        isConnected: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        message:
            'Tidak ada koneksi internet pada perangkat. Periksa Wi-Fi atau data seluler.',
      );
    }

    try {
      final testUrl =
          'https://api.bmkg.go.id/publik/prakiraan-cuaca?adm4=${Uri.encodeComponent(adm4)}';
      final response = await _dio
          .get<dynamic>(
            testUrl,
            options: Options(
              sendTimeout: AppConstants.bmkgPingConnectTimeout,
              receiveTimeout: AppConstants.bmkgPingReceiveTimeout,
              responseType: ResponseType.plain,
              headers: {'Cache-Control': 'no-cache'},
            ),
          )
          .timeout(
            AppConstants.bmkgPingConnectTimeout +
                AppConstants.bmkgPingReceiveTimeout,
          );
      stopwatch.stop();

      final elapsed = stopwatch.elapsedMilliseconds;
      final statusCode = response.statusCode ?? 0;

      if (statusCode == 200 && response.data != null) {
        final rawPayload = _extractJsonString(response.data);
        if (_isValidJsonPayload(rawPayload)) {
          return (
            isConnected: true,
            latencyMs: elapsed,
            message: 'Server BMKG aktif • Waktu respons $elapsed ms',
          );
        }
        return (
          isConnected: false,
          latencyMs: elapsed,
          message:
              'Server BMKG merespons (200), namun format JSON tidak valid ($elapsed ms)',
        );
      }

      return (
        isConnected: false,
        latencyMs: elapsed,
        message: 'Server BMKG merespons kode $statusCode ($elapsed ms)',
      );
    } on DioException catch (e) {
      stopwatch.stop();
      final err = _mapDioException(e);
      return (
        isConnected: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        message: '${err.message} (${stopwatch.elapsedMilliseconds} ms)',
      );
    } on TimeoutException {
      stopwatch.stop();
      return (
        isConnected: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        message:
            'Server BMKG tidak merespons (timeout ${stopwatch.elapsedMilliseconds} ms).',
      );
    } catch (e) {
      stopwatch.stop();
      return (
        isConnected: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        message:
            'Gagal terhubung ke server BMKG (${stopwatch.elapsedMilliseconds} ms).',
      );
    }
  }

  String _extractJsonString(dynamic data) {
    if (data is String) {
      return data;
    }
    return jsonEncode(data);
  }

  bool _isValidJsonPayload(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    try {
      final decoded = jsonDecode(trimmed);
      return decoded is Map<String, dynamic> && decoded.containsKey('data');
    } catch (_) {
      return false;
    }
  }

  AppError _mapDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.error is TimeoutException) {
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

    if (e.type == DioExceptionType.badCertificate ||
        e.error is HandshakeException ||
        e.error is TlsException) {
      return AppError(
        type: AppErrorType.server,
        message: 'Gagal verifikasi koneksi aman (TLS) ke server BMKG.',
        cause: e,
      );
    }

    if (e.type == DioExceptionType.connectionError ||
        e.error is SocketException ||
        e.error is HttpException) {
      return AppError.network(e);
    }

    if (statusCode == null) {
      return AppError.network(e);
    }
    return AppError.invalidData(e);
  }
}
