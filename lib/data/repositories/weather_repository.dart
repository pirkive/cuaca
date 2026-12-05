import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../core/constants/weather_codes.dart';
import '../../core/error/app_error.dart';
import '../../domain/entities/location_and_settings.dart';
import '../../domain/entities/weather_entities.dart';
import '../local/app_database.dart';
import '../local/local_prefs_service.dart';
import '../remote/bmkg_api_client.dart';

typedef MockJsonLoader = Future<String> Function();

class WeatherRepository {
  final BmkgApiClient _apiClient;
  final AppDatabase _db;
  final LocalPrefsService _prefs;
  final MockJsonLoader _mockJsonLoader;
  final Map<String, DateTime> _lastManualRefresh = {};

  WeatherRepository({
    BmkgApiClient? apiClient,
    AppDatabase? db,
    LocalPrefsService? prefs,
    MockJsonLoader? mockJsonLoader,
  }) : _apiClient = apiClient ?? BmkgApiClient(),
       _db = db ?? AppDatabase.instance,
       _prefs = prefs ?? LocalPrefsService(),
       _mockJsonLoader = mockJsonLoader ?? _defaultMockLoader;

  static Future<String> _defaultMockLoader() {
    return rootBundle.loadString('assets/mocks/weather_mock.json');
  }

  /// Mengambil prakiraan cuaca untuk suatu lokasi (cache-first + fallback offline otomatis).
  Future<WeatherForecast> getForecast(
    RegionLocation location, {
    bool forceRefresh = false,
  }) async {
    final adm4 = location.adm4;
    final isApprox = location.confidence == LocationConfidence.low;

    // 1. Cek jeda refresh manual 60 detik
    if (forceRefresh) {
      final last = _lastManualRefresh[adm4];
      if (last != null &&
          DateTime.now().difference(last) <
              AppConstants.weatherManualRefreshCooldown) {
        final cached = await _readFromSqliteCache(adm4, isApprox);
        if (cached != null) {
          final isOnline = await _apiClient.hasInternetConnection();
          return cached.copyWith(
            isOfflineMode: !isOnline,
            offlineReason: isOnline ? null : 'Perangkat sedang offline.',
          );
        }
      }
    }

    // 2. Jika tidak forceRefresh, cek apakah cache SQLite masih segar (< 3 jam)
    if (!forceRefresh) {
      final cached = await _readFromSqliteCache(adm4, isApprox);
      if (cached != null) {
        final age = DateTime.now().difference(cached.fetchedAt);
        if (age < AppConstants.weatherCacheTtl) {
          final isOnline = await _apiClient.hasInternetConnection();
          return cached.copyWith(
            isOfflineMode: !isOnline,
            offlineReason: isOnline ? null : 'Perangkat sedang offline.',
          );
        }
      }
    }

    // 3. Ambil dari jaringan (API BMKG)
    try {
      final rawJson = await _apiClient.fetchWeatherRawJson(adm4);
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final forecast = WeatherForecast.fromBmkgJson(
        decoded,
        fetchedAt: DateTime.now(),
        isFromCache: false,
        isOfflineMode: false,
        isMockFallback: false,
        isApproximateLocation: isApprox,
      );

      // Simpan ke SQLite cache & snapshot Favorit (best-effort agar tidak menggagalkan respons live)
      await _persistForecastCache(adm4, rawJson, forecast);

      if (forceRefresh) {
        _lastManualRefresh[adm4] = DateTime.now();
      }
      return forecast;
    } on AppError catch (e) {
      return _resolveOfflineFallback(
        location,
        isApprox: isApprox,
        reason: e.message,
      );
    } catch (_) {
      return _resolveOfflineFallback(
        location,
        isApprox: isApprox,
        reason: 'Gagal memuat data terbaru dari BMKG.',
      );
    }
  }

  Future<void> _persistForecastCache(
    String adm4,
    String rawJson,
    WeatherForecast forecast,
  ) async {
    try {
      await _db.saveWeatherCache(
        adm4: adm4,
        jsonBody: rawJson,
        analysisDate: forecast.analysisDate.toIso8601String(),
      );

      final slot = forecast.currentSlot();
      await _db.updateFavoriteWeatherSnapshot(
        adm4: adm4,
        tempC: slot.tempC,
        weatherCode: slot.weatherCode,
        humidity: slot.humidity,
        windSpeedKmh: slot.windSpeedKmh,
        cloudCoverPct: slot.cloudCoverPct,
      );
    } catch (_) {
      // Jangan gagalkan tampilan live jika penyimpanan lokal sementara terkendala
    }
  }

  /// Fallback otomatis: SQLite cache wilayah -> weather_mock.json -> cache terakhir SQLite.
  Future<WeatherForecast> _resolveOfflineFallback(
    RegionLocation location, {
    required bool isApprox,
    required String reason,
  }) async {
    final cachedForRegion = await _readFromSqliteCache(location.adm4, isApprox);
    if (cachedForRegion != null) {
      return cachedForRegion.copyWith(
        isFromCache: true,
        isOfflineMode: true,
        isMockFallback: false,
        offlineReason: reason,
      );
    }

    try {
      return await _loadBundledMock(location, isApprox, reason: reason);
    } catch (_) {
      final latestCache = await _readLatestSqliteCache(location, isApprox);
      if (latestCache != null) {
        return latestCache.copyWith(
          isFromCache: true,
          isOfflineMode: true,
          isMockFallback: false,
          offlineReason: reason,
        );
      }
      rethrow;
    }
  }

  Future<WeatherForecast?> _readFromSqliteCache(
    String adm4,
    bool isApprox,
  ) async {
    try {
      final row = await _db.getWeatherCache(adm4);
      if (row == null) return null;
      return _parseCachedRow(row, isApprox: isApprox);
    } catch (_) {
      return null;
    }
  }

  Future<WeatherForecast?> _readLatestSqliteCache(
    RegionLocation location,
    bool isApprox,
  ) async {
    try {
      final row = await _db.getLatestWeatherCache();
      if (row == null) return null;
      final parsed = _parseCachedRow(row, isApprox: isApprox);
      if (parsed == null) return null;
      if (parsed.location.adm4 == location.adm4) {
        return parsed;
      }
      return parsed.copyWith(location: _weatherLocationFromRegion(location));
    } catch (_) {
      return null;
    }
  }

  WeatherForecast? _parseCachedRow(CacheRow row, {required bool isApprox}) {
    try {
      final rawJson = row['json_body'] as String;
      final fetchedMs = row['fetched_at'] as int? ?? 0;
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      return WeatherForecast.fromBmkgJson(
        decoded,
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(fetchedMs),
        isFromCache: true,
        isApproximateLocation: isApprox,
      );
    } catch (_) {
      return null;
    }
  }

  Future<WeatherForecast> _loadBundledMock(
    RegionLocation location,
    bool isApprox, {
    String? reason,
  }) async {
    final raw = await _mockJsonLoader();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final parsed = WeatherForecast.fromBmkgJson(
      decoded,
      fetchedAt: DateTime.now(),
      isFromCache: true,
      isOfflineMode: true,
      isMockFallback: true,
      offlineReason: reason,
      isApproximateLocation: isApprox,
    );

    if (parsed.location.adm4 == location.adm4) {
      return parsed;
    }
    return parsed.copyWith(location: _weatherLocationFromRegion(location));
  }

  WeatherLocation _weatherLocationFromRegion(RegionLocation location) {
    return WeatherLocation.fromRegion(
      adm4: location.adm4,
      village: location.village,
      district: location.district,
      city: location.city,
      province: location.province,
      lat: location.lat,
      lon: location.lon,
    );
  }

  bool isManualRefreshOnCooldown(String adm4) {
    final last = _lastManualRefresh[adm4];
    if (last == null) return false;
    return DateTime.now().difference(last) <
        AppConstants.weatherManualRefreshCooldown;
  }

  Future<BmkgPingResult> testBmkgConnection({String adm4 = '16.71.04.1003'}) {
    return _apiClient.pingBmkgServer(adm4: adm4);
  }

  Future<void> clearCache() => _db.clearWeatherCache();

  Future<({int cachedCount, int approximateBytes})> getCacheStats() =>
      _db.getCacheStats();

  Future<List<RegionLocation>> getFavorites() => _db.getFavorites();

  Future<bool> addFavorite(RegionLocation location) =>
      _db.addFavorite(location);

  Future<void> removeFavorite(String adm4) => _db.removeFavorite(adm4);

  Future<void> setPrimaryFavorite(String adm4) async {
    await _db.setPrimaryFavorite(adm4);
    final favs = await _db.getFavorites();
    final primary = favs.where((f) => f.adm4 == adm4).firstOrNull;
    if (primary != null) {
      await _prefs.saveActiveLocation(primary);
    }
  }
}
