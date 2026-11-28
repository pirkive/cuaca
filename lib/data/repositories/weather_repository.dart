import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../core/constants/weather_codes.dart';
import '../../core/error/app_error.dart';
import '../../domain/entities/location_and_settings.dart';
import '../../domain/entities/weather_entities.dart';
import '../local/app_database.dart';
import '../local/local_prefs_service.dart';
import '../remote/bmkg_api_client.dart';

class WeatherRepository {
  final BmkgApiClient _apiClient;
  final AppDatabase _db;
  final LocalPrefsService _prefs;
  final Map<String, DateTime> _lastManualRefresh = {};

  WeatherRepository({
    BmkgApiClient? apiClient,
    AppDatabase? db,
    LocalPrefsService? prefs,
  }) : _apiClient = apiClient ?? BmkgApiClient(),
       _db = db ?? AppDatabase.instance,
       _prefs = prefs ?? LocalPrefsService();

  /// Mengambil prakiraan cuaca untuk suatu lokasi (cache-first + fallback offline)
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
        if (cached != null) return cached;
      }
    }

    // 2. Jika tidak forceRefresh, cek apakah cache masih segar (< 3 jam)
    if (!forceRefresh) {
      final cached = await _readFromSqliteCache(adm4, isApprox);
      if (cached != null) {
        final age = DateTime.now().difference(cached.fetchedAt);
        if (age < AppConstants.weatherCacheTtl) {
          return cached;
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
        isApproximateLocation: isApprox,
      );

      // Simpan ke SQLite cache
      await _db.saveWeatherCache(
        adm4: adm4,
        jsonBody: rawJson,
        analysisDate: forecast.analysisDate.toIso8601String(),
      );

      // Update snapshot cuaca jika lokasi ini ada di Favorit
      final slot = forecast.currentSlot();
      await _db.updateFavoriteWeatherSnapshot(
        adm4: adm4,
        tempC: slot.tempC,
        weatherCode: slot.weatherCode,
        humidity: slot.humidity,
        windSpeedKmh: slot.windSpeedKmh,
        cloudCoverPct: slot.cloudCoverPct,
      );

      if (forceRefresh) {
        _lastManualRefresh[adm4] = DateTime.now();
      }
      return forecast;
    } on AppError {
      // 4. Jaringan/API gagal -> fallback ke cache SQLite jika tersedia
      final staleCache = await _readFromSqliteCache(adm4, isApprox);
      if (staleCache != null) {
        return staleCache;
      }
      // Jika cache kosong & lokasi default Palembang, fallback ke mock lokal agar tidak blank
      if (adm4 == LocalPrefsService.defaultLocation.adm4) {
        return _loadBundledMock(isApprox);
      }
      rethrow;
    } catch (e) {
      final staleCache = await _readFromSqliteCache(adm4, isApprox);
      if (staleCache != null) {
        return staleCache;
      }
      throw AppError.invalidData(e);
    }
  }

  Future<WeatherForecast?> _readFromSqliteCache(
    String adm4,
    bool isApprox,
  ) async {
    final row = await _db.getWeatherCache(adm4);
    if (row == null) return null;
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

  Future<WeatherForecast> _loadBundledMock(bool isApprox) async {
    final raw = await rootBundle.loadString('assets/mocks/weather_mock.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return WeatherForecast.fromBmkgJson(
      decoded,
      fetchedAt: DateTime.now(),
      isFromCache: true,
      isApproximateLocation: isApprox,
    );
  }

  bool isManualRefreshOnCooldown(String adm4) {
    final last = _lastManualRefresh[adm4];
    if (last == null) return false;
    return DateTime.now().difference(last) <
        AppConstants.weatherManualRefreshCooldown;
  }

  Future<({bool isConnected, int latencyMs, String message})>
  testBmkgConnection() {
    return _apiClient.pingBmkgServer();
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
