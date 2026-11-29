import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/weather_codes.dart';
import '../../domain/entities/location_and_settings.dart';

typedef CacheRow = Map<String, dynamic>;

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const String _dbName = 'cuaca_bmkg_cache.db';
  static const int _dbVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE weather_cache (
            adm4 TEXT PRIMARY KEY,
            json_body TEXT NOT NULL,
            fetched_at INTEGER NOT NULL,
            analysis_date TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE favorite_location (
            adm4 TEXT PRIMARY KEY,
            village TEXT NOT NULL,
            district TEXT NOT NULL,
            city TEXT NOT NULL,
            province TEXT NOT NULL,
            lat REAL NOT NULL,
            lon REAL NOT NULL,
            is_primary INTEGER NOT NULL DEFAULT 0,
            added_at INTEGER NOT NULL,
            sort_order INTEGER NOT NULL DEFAULT 0,
            cached_temp_c REAL,
            cached_weather_code INTEGER,
            cached_humidity INTEGER,
            cached_wind_kmh REAL,
            cached_cloud_pct INTEGER
          )
        ''');

        await db.execute('''
          CREATE TABLE recent_search (
            adm4 TEXT PRIMARY KEY,
            village TEXT NOT NULL,
            district TEXT NOT NULL,
            city TEXT NOT NULL,
            province TEXT NOT NULL,
            lat REAL NOT NULL,
            lon REAL NOT NULL,
            searched_at INTEGER NOT NULL
          )
        ''');

        await _seedInitialFavorites(db);
      },
    );
  }

  /// Seed awal 4 kelurahan Palembang persis seperti desain Figma
  Future<void> _seedInitialFavorites(Database db) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final initialItems = [
      {
        'adm4': '16.71.04.1003',
        'village': '24 Ilir',
        'district': 'Bukit Kecil',
        'city': 'Kota Palembang',
        'province': 'Sumatera Selatan',
        'lat': -2.9896,
        'lon': 104.7458,
        'is_primary': 1,
        'added_at': now,
        'sort_order': 0,
        'cached_temp_c': 29.0,
        'cached_weather_code': 1,
        'cached_humidity': 78,
        'cached_wind_kmh': 18.0,
        'cached_cloud_pct': 65,
      },
      {
        'adm4': '16.71.07.1004',
        'village': 'Demang Lebar Daun',
        'district': 'Ilir Barat I',
        'city': 'Kota Palembang',
        'province': 'Sumatera Selatan',
        'lat': -2.9762,
        'lon': 104.7294,
        'is_primary': 0,
        'added_at': now - 1000,
        'sort_order': 1,
        'cached_temp_c': 30.0,
        'cached_weather_code': 4,
        'cached_humidity': 72,
        'cached_wind_kmh': 14.0,
        'cached_cloud_pct': 80,
      },
      {
        'adm4': '16.71.04.1002',
        'village': 'Talang Semut',
        'district': 'Bukit Kecil',
        'city': 'Kota Palembang',
        'province': 'Sumatera Selatan',
        'lat': -2.9935,
        'lon': 104.7412,
        'is_primary': 0,
        'added_at': now - 2000,
        'sort_order': 2,
        'cached_temp_c': 28.0,
        'cached_weather_code': 60,
        'cached_humidity': 85,
        'cached_wind_kmh': 20.0,
        'cached_cloud_pct': 95,
      },
      {
        'adm4': '16.71.05.1003',
        'village': '16 Ilir',
        'district': 'Ilir Timur I',
        'city': 'Kota Palembang',
        'province': 'Sumatera Selatan',
        'lat': -2.9881,
        'lon': 104.7601,
        'is_primary': 0,
        'added_at': now - 3000,
        'sort_order': 3,
        'cached_temp_c': 29.0,
        'cached_weather_code': 1,
        'cached_humidity': 75,
        'cached_wind_kmh': 15.0,
        'cached_cloud_pct': 45,
      },
    ];

    for (final item in initialItems) {
      await db.insert(
        'favorite_location',
        item,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  // --- WEATHER CACHE (LRU maks 30 entri) ---

  Future<void> saveWeatherCache({
    required String adm4,
    required String jsonBody,
    String? analysisDate,
  }) async {
    final db = await database;
    await db.insert('weather_cache', {
      'adm4': adm4,
      'json_body': jsonBody,
      'fetched_at': DateTime.now().millisecondsSinceEpoch,
      'analysis_date': analysisDate,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    await db.execute('''
      DELETE FROM weather_cache
      WHERE adm4 NOT IN (
        SELECT adm4 FROM weather_cache
        ORDER BY fetched_at DESC
        LIMIT ${AppConstants.maxWeatherCacheEntries}
      )
    ''');
  }

  Future<CacheRow?> getWeatherCache(String adm4) async {
    final db = await database;
    final rows = await db.query(
      'weather_cache',
      where: 'adm4 = ?',
      whereArgs: [adm4],
      limit: 1,
    );
    return rows.isNotEmpty ? rows.first : null;
  }

  /// Mengambil entri cache cuaca terakhir dari SQLite jika cache wilayah spesifik belum ada.
  Future<CacheRow?> getLatestWeatherCache() async {
    final db = await database;
    final rows = await db.query(
      'weather_cache',
      orderBy: 'fetched_at DESC',
      limit: 1,
    );
    return rows.isNotEmpty ? rows.first : null;
  }

  Future<void> clearWeatherCache() async {
    final db = await database;
    await db.delete('weather_cache');
  }

  Future<({int cachedCount, int approximateBytes})> getCacheStats() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) as cnt, COALESCE(SUM(LENGTH(json_body)), 0) as total_bytes FROM weather_cache',
    );
    final first = rows.first;
    final count = (first['cnt'] as int?) ?? 0;
    final bytes = (first['total_bytes'] as int?) ?? 0;
    return (cachedCount: count, approximateBytes: bytes);
  }

  // --- FAVORITE LOCATIONS (maks 10) ---

  Future<List<RegionLocation>> getFavorites() async {
    final db = await database;
    final rows = await db.query(
      'favorite_location',
      orderBy: 'is_primary DESC, sort_order ASC, added_at DESC',
    );
    return rows.map(_rowToRegionLocation).toList();
  }

  Future<bool> addFavorite(RegionLocation loc) async {
    final db = await database;
    final existing = await db.query('favorite_location');
    final alreadyExists = existing.any((r) => r['adm4'] == loc.adm4);
    if (!alreadyExists && existing.length >= AppConstants.maxFavorites) {
      return false;
    }

    await db.insert('favorite_location', {
      'adm4': loc.adm4,
      'village': loc.village,
      'district': loc.district,
      'city': loc.city,
      'province': loc.province,
      'lat': loc.lat,
      'lon': loc.lon,
      'is_primary': loc.isPrimary ? 1 : 0,
      'added_at': DateTime.now().millisecondsSinceEpoch,
      'sort_order': existing.length,
      'cached_temp_c': loc.cachedTempC,
      'cached_weather_code': loc.cachedWeatherCode,
      'cached_humidity': loc.cachedHumidity,
      'cached_wind_kmh': loc.cachedWindSpeedKmh,
      'cached_cloud_pct': loc.cachedCloudCoverPct,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    return true;
  }

  Future<void> removeFavorite(String adm4) async {
    final db = await database;
    await db.delete('favorite_location', where: 'adm4 = ?', whereArgs: [adm4]);
  }

  Future<void> setPrimaryFavorite(String adm4) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update('favorite_location', {'is_primary': 0});
      await txn.update(
        'favorite_location',
        {'is_primary': 1},
        where: 'adm4 = ?',
        whereArgs: [adm4],
      );
    });
  }

  Future<void> updateFavoriteWeatherSnapshot({
    required String adm4,
    required double tempC,
    required int weatherCode,
    required int humidity,
    required double windSpeedKmh,
    required int cloudCoverPct,
  }) async {
    final db = await database;
    await db.update(
      'favorite_location',
      {
        'cached_temp_c': tempC,
        'cached_weather_code': weatherCode,
        'cached_humidity': humidity,
        'cached_wind_kmh': windSpeedKmh,
        'cached_cloud_pct': cloudCoverPct,
      },
      where: 'adm4 = ?',
      whereArgs: [adm4],
    );
  }

  RegionLocation _rowToRegionLocation(CacheRow row) {
    return RegionLocation(
      adm4: row['adm4'] as String,
      village: row['village'] as String,
      district: row['district'] as String,
      city: row['city'] as String,
      province: row['province'] as String,
      lat: (row['lat'] as num).toDouble(),
      lon: (row['lon'] as num).toDouble(),
      isPrimary: (row['is_primary'] as int? ?? 0) == 1,
      cachedTempC: (row['cached_temp_c'] as num?)?.toDouble(),
      cachedWeatherCode: row['cached_weather_code'] as int?,
      cachedHumidity: row['cached_humidity'] as int?,
      cachedWindSpeedKmh: (row['cached_wind_kmh'] as num?)?.toDouble(),
      cachedCloudCoverPct: row['cached_cloud_pct'] as int?,
    );
  }
}
