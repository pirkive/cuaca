import 'dart:io';

import 'package:cuaca_bmkg/core/error/app_error.dart';
import 'package:cuaca_bmkg/data/local/app_database.dart';
import 'package:cuaca_bmkg/data/local/local_prefs_service.dart';
import 'package:cuaca_bmkg/data/remote/bmkg_api_client.dart';
import 'package:cuaca_bmkg/data/repositories/weather_repository.dart';
import 'package:cuaca_bmkg/domain/entities/location_and_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBmkgApiClient extends Mock implements BmkgApiClient {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockLocalPrefsService extends Mock implements LocalPrefsService {}

const String _sampleLiveJson = '''
{
  "lokasi": {
    "adm4": "16.71.07.1004",
    "desa": "Demang Lebar Daun",
    "kecamatan": "Ilir Barat I",
    "kotkab": "Kota Palembang",
    "provinsi": "Sumatera Selatan",
    "timezone": "+0700",
    "lat": -2.9762,
    "lon": 104.7294
  },
  "data": [
    {
      "cuaca": [
        [
          {
            "utc_datetime": "2026-11-29 06:00:00",
            "local_datetime": "2026-11-29 13:00:00",
            "t": 31,
            "hu": 70,
            "weather": 1,
            "weather_desc": "Cerah Berawan",
            "ws": 14,
            "wd": "SW",
            "wd_to": "NE",
            "wd_deg": 225,
            "tcc": 45,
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
  late _MockBmkgApiClient mockApi;
  late _MockAppDatabase mockDb;
  late _MockLocalPrefsService mockPrefs;
  late String bundledMockJson;
  late WeatherRepository repository;

  const defaultPalembang = LocalPrefsService.defaultLocation;
  const demangLocation = RegionLocation(
    adm4: '16.71.07.1004',
    village: 'Demang Lebar Daun',
    district: 'Ilir Barat I',
    city: 'Kota Palembang',
    province: 'Sumatera Selatan',
    lat: -2.9762,
    lon: 104.7294,
  );

  setUpAll(() {
    bundledMockJson = File('assets/mocks/weather_mock.json').readAsStringSync();
  });

  setUp(() {
    mockApi = _MockBmkgApiClient();
    mockDb = _MockAppDatabase();
    mockPrefs = _MockLocalPrefsService();

    when(() => mockApi.hasInternetConnection()).thenAnswer((_) async => true);
    when(
      () => mockDb.saveWeatherCache(
        adm4: any(named: 'adm4'),
        jsonBody: any(named: 'jsonBody'),
        analysisDate: any(named: 'analysisDate'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockDb.updateFavoriteWeatherSnapshot(
        adm4: any(named: 'adm4'),
        tempC: any(named: 'tempC'),
        weatherCode: any(named: 'weatherCode'),
        humidity: any(named: 'humidity'),
        windSpeedKmh: any(named: 'windSpeedKmh'),
        cloudCoverPct: any(named: 'cloudCoverPct'),
      ),
    ).thenAnswer((_) async {});

    repository = WeatherRepository(
      apiClient: mockApi,
      db: mockDb,
      prefs: mockPrefs,
      mockJsonLoader: () async => bundledMockJson,
    );
  });

  group('WeatherRepository offline fallback & cache', () {
    test('mengembalikan data live dan menyimpan ke SQLite saat API berhasil', () async {
      when(() => mockDb.getWeatherCache(demangLocation.adm4))
          .thenAnswer((_) async => null);
      when(() => mockApi.fetchWeatherRawJson(demangLocation.adm4))
          .thenAnswer((_) async => _sampleLiveJson);

      final forecast = await repository.getForecast(demangLocation);

      expect(forecast.isFromCache, isFalse);
      expect(forecast.isOfflineMode, isFalse);
      expect(forecast.isMockFallback, isFalse);
      expect(forecast.location.village, 'Demang Lebar Daun');
      verify(
        () => mockDb.saveWeatherCache(
          adm4: demangLocation.adm4,
          jsonBody: _sampleLiveJson,
          analysisDate: any(named: 'analysisDate'),
        ),
      ).called(1);
    });

    test('otomatis fallback ke cache SQLite terakhir saat API timeout', () async {
      final staleTime = DateTime.now().subtract(const Duration(hours: 6));
      when(() => mockDb.getWeatherCache(demangLocation.adm4)).thenAnswer(
        (_) async => {
          'adm4': demangLocation.adm4,
          'json_body': _sampleLiveJson,
          'fetched_at': staleTime.millisecondsSinceEpoch,
        },
      );
      when(() => mockApi.fetchWeatherRawJson(demangLocation.adm4))
          .thenThrow(AppError.timeout());

      final forecast = await repository.getForecast(demangLocation);

      expect(forecast.isFromCache, isTrue);
      expect(forecast.isOfflineMode, isTrue);
      expect(forecast.isMockFallback, isFalse);
      expect(forecast.location.village, 'Demang Lebar Daun');
    });

    test(
      'otomatis fallback ke weather_mock.json untuk lokasi mana pun saat API gagal dan cache kosong',
      () async {
        when(() => mockDb.getWeatherCache(demangLocation.adm4))
            .thenAnswer((_) async => null);
        when(() => mockApi.fetchWeatherRawJson(demangLocation.adm4))
            .thenThrow(AppError.network());

        final forecast = await repository.getForecast(demangLocation);

        expect(forecast.isFromCache, isTrue);
        expect(forecast.isOfflineMode, isTrue);
        expect(forecast.isMockFallback, isTrue);
        expect(forecast.location.adm4, demangLocation.adm4);
        expect(forecast.location.village, 'Demang Lebar Daun');
        expect(forecast.slots, isNotEmpty);
      },
    );

    test(
      'otomatis fallback ke weather_mock.json untuk lokasi default saat cache kosong',
      () async {
        when(() => mockDb.getWeatherCache(defaultPalembang.adm4))
            .thenAnswer((_) async => null);
        when(() => mockApi.fetchWeatherRawJson(defaultPalembang.adm4))
            .thenThrow(AppError.timeout());

        final forecast = await repository.getForecast(defaultPalembang);

        expect(forecast.isFromCache, isTrue);
        expect(forecast.isOfflineMode, isTrue);
        expect(forecast.isMockFallback, isTrue);
        expect(forecast.location.village, '24 Ilir');
      },
    );

    test(
      'menandai Mode Offline jika cache SQLite masih segar tetapi perangkat offline',
      () async {
        final freshTime = DateTime.now().subtract(const Duration(minutes: 15));
        when(() => mockDb.getWeatherCache(demangLocation.adm4)).thenAnswer(
          (_) async => {
            'adm4': demangLocation.adm4,
            'json_body': _sampleLiveJson,
            'fetched_at': freshTime.millisecondsSinceEpoch,
          },
        );
        when(() => mockApi.hasInternetConnection())
            .thenAnswer((_) async => false);

        final forecast = await repository.getForecast(demangLocation);

        expect(forecast.isFromCache, isTrue);
        expect(forecast.isOfflineMode, isTrue);
        verifyNever(() => mockApi.fetchWeatherRawJson(any()));
      },
    );

    test(
      'tidak menampilkan Mode Offline jika cache segar dipakai saat perangkat online',
      () async {
        final freshTime = DateTime.now().subtract(const Duration(minutes: 15));
        when(() => mockDb.getWeatherCache(demangLocation.adm4)).thenAnswer(
          (_) async => {
            'adm4': demangLocation.adm4,
            'json_body': _sampleLiveJson,
            'fetched_at': freshTime.millisecondsSinceEpoch,
          },
        );
        when(() => mockApi.hasInternetConnection())
            .thenAnswer((_) async => true);

        final forecast = await repository.getForecast(demangLocation);

        expect(forecast.isFromCache, isTrue);
        expect(forecast.isOfflineMode, isFalse);
      },
    );
  });
}
