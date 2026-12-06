import 'dart:convert';
import 'dart:typed_data';

import 'package:cuaca_bmkg/core/error/app_error.dart';
import 'package:cuaca_bmkg/data/remote/bmkg_api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubHttpClientAdapter implements HttpClientAdapter {
  int callCount = 0;
  final Future<ResponseBody> Function(RequestOptions options, int attempt)
  onFetch;

  _StubHttpClientAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    callCount++;
    return onFetch(options, callCount);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponseBody(String body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    body,
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json; charset=utf-8'],
    },
  );
}

const String _validBmkgSampleJson = '''
{
  "lokasi": {
    "adm4": "16.71.04.1003",
    "desa": "24 Ilir",
    "kecamatan": "Bukit Kecil",
    "kotkab": "Kota Palembang",
    "provinsi": "Sumatera Selatan",
    "timezone": "+0700",
    "lat": -2.9896,
    "lon": 104.7458
  },
  "data": [
    {
      "cuaca": [
        [
          {
            "utc_datetime": "2026-11-29 06:00:00",
            "local_datetime": "2026-11-29 13:00:00",
            "t": 30,
            "hu": 75,
            "weather": 1,
            "weather_desc": "Cerah Berawan",
            "ws": 15,
            "wd": "SW",
            "wd_to": "NE",
            "wd_deg": 225,
            "tcc": 50,
            "tp": 0.0,
            "vs_text": "10 km",
            "analysis_date": "2026-11-29T06:00:00Z"
          }
        ]
      ]
    }
  ]
}
''';

void main() {
  Dio buildDioWithAdapter(_StubHttpClientAdapter adapter) {
    final dio = Dio(BaseOptions(responseType: ResponseType.plain));
    dio.httpClientAdapter = adapter;
    return dio;
  }

  group('BmkgApiClient', () {
    test(
      'langsung gagal cepat jika perangkat tidak memiliki koneksi jaringan',
      () async {
        final adapter = _StubHttpClientAdapter((_, _) async {
          return _jsonResponseBody(_validBmkgSampleJson);
        });
        final client = BmkgApiClient(
          dio: buildDioWithAdapter(adapter),
          connectivityChecker: () async => false,
        );

        await expectLater(
          () => client.fetchWeatherRawJson('16.71.04.1003'),
          throwsA(
            isA<AppError>().having((e) => e.type, 'type', AppErrorType.network),
          ),
        );
        expect(adapter.callCount, 0);
      },
    );

    test('tidak mengulang berkali-kali saat server timeout agar loading tidak macet', () async {
      final adapter = _StubHttpClientAdapter((options, _) async {
        throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 15),
          requestOptions: options,
        );
      });
      final client = BmkgApiClient(
        dio: buildDioWithAdapter(adapter),
        connectivityChecker: () async => true,
      );

      await expectLater(
        () => client.fetchWeatherRawJson('16.71.04.1003'),
        throwsA(
          isA<AppError>().having((e) => e.type, 'type', AppErrorType.timeout),
        ),
      );
      expect(adapter.callCount, 1);
    });

    test(
      'melakukan 1 kali retry cepat untuk error server 503 sementara',
      () async {
        final adapter = _StubHttpClientAdapter((options, attempt) async {
          if (attempt == 1) {
            return _jsonResponseBody('Service Unavailable', statusCode: 503);
          }
          return _jsonResponseBody(_validBmkgSampleJson);
        });
        final client = BmkgApiClient(
          dio: buildDioWithAdapter(adapter),
          connectivityChecker: () async => true,
        );

        final result = await client.fetchWeatherRawJson('16.71.04.1003');
        expect(adapter.callCount, 2);
        expect(jsonDecode(result), contains('data'));
      },
    );

    test('menolak payload HTML/non-JSON walau status HTTP 200', () async {
      final adapter = _StubHttpClientAdapter((_, _) async {
        return _jsonResponseBody('<html>Maintenance BMKG</html>');
      });
      final client = BmkgApiClient(
        dio: buildDioWithAdapter(adapter),
        connectivityChecker: () async => true,
      );

      await expectLater(
        () => client.fetchWeatherRawJson('16.71.04.1003'),
        throwsA(
          isA<AppError>().having(
            (e) => e.type,
            'type',
            AppErrorType.invalidData,
          ),
        ),
      );
    });

    test('pingBmkgServer melakukan request asli ke api.bmkg.go.id dan melaporkan latensi', () async {
      Uri? requestedUri;
      final adapter = _StubHttpClientAdapter((options, _) async {
        requestedUri = options.uri;
        await Future<void>.delayed(const Duration(milliseconds: 15));
        return _jsonResponseBody(_validBmkgSampleJson);
      });
      final client = BmkgApiClient(
        dio: buildDioWithAdapter(adapter),
        connectivityChecker: () async => true,
      );

      final result = await client.pingBmkgServer(adm4: '16.71.07.1004');

      expect(requestedUri?.host, 'api.bmkg.go.id');
      expect(requestedUri?.path, '/publik/prakiraan-cuaca');
      expect(requestedUri?.queryParameters['adm4'], '16.71.07.1004');
      expect(result.isConnected, isTrue);
      expect(result.latencyMs, greaterThanOrEqualTo(0));
      expect(result.message, contains('aktif'));
      expect(result.message, contains('ms'));
    });

    test(
      'pingBmkgServer melaporkan status non-aktif saat perangkat offline',
      () async {
        final adapter = _StubHttpClientAdapter((_, _) async {
          return _jsonResponseBody(_validBmkgSampleJson);
        });
        final client = BmkgApiClient(
          dio: buildDioWithAdapter(adapter),
          connectivityChecker: () async => false,
        );

        final result = await client.pingBmkgServer();

        expect(result.isConnected, isFalse);
        expect(adapter.callCount, 0);
        expect(result.message, contains('Tidak ada koneksi internet'));
      },
    );

    test('pingBmkgServer menangani timeout server dengan aman', () async {
      final adapter = _StubHttpClientAdapter((options, _) async {
        throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 12),
          requestOptions: options,
        );
      });
      final client = BmkgApiClient(
        dio: buildDioWithAdapter(adapter),
        connectivityChecker: () async => true,
      );

      final result = await client.pingBmkgServer();

      expect(result.isConnected, isFalse);
      expect(result.message, contains('Koneksi habis waktu'));
    });
  });
}
