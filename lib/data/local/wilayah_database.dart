import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/weather_codes.dart';
import '../../domain/entities/location_and_settings.dart';

/// Mengelola akses baca-saja ke database wilayah Kemendagri (`wilayah.sqlite`)
/// yang di-bundle di `assets/data/wilayah.sqlite`.
class WilayahDatabase {
  WilayahDatabase._();
  static final WilayahDatabase instance = WilayahDatabase._();

  static const String _assetPath = 'assets/data/wilayah.sqlite';
  static const String _dbFileName = 'wilayah.sqlite';

  Database? _database;
  Future<Database>? _openingFuture;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;

    _openingFuture ??= _openBundledDatabase()
        .then((db) {
          _database = db;
          return db;
        })
        .whenComplete(() {
          _openingFuture = null;
        });

    return _openingFuture!;
  }

  Future<Database> _openBundledDatabase() async {
    final dbDir = await getDatabasesPath();
    final targetPath = p.join(dbDir, _dbFileName);
    final file = File(targetPath);

    if (!await file.exists() || await file.length() == 0) {
      await file.parent.create(recursive: true);
      final data = await rootBundle.load(_assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );

      // Tulis ke file sementara lalu rename agar tidak korup jika terpotong.
      final tempFile = File('$targetPath.tmp');
      await tempFile.writeAsBytes(bytes, flush: true);
      await tempFile.rename(targetPath);
    }

    return openReadOnlyDatabase(targetPath);
  }

  /// Mencari kelurahan/desa (`adm4`) dari `wilayah.sqlite` secara offline.
  Future<List<RegionLocation>> searchWilayah({
    String query = '',
    String? districtFilter,
    int limit = AppConstants.maxSearchResults,
  }) async {
    final db = await database;
    final cleanQuery = query.trim().toLowerCase();

    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (districtFilter != null && districtFilter.trim().isNotEmpty) {
      whereClauses.add('LOWER(district) = ?');
      whereArgs.add(districtFilter.trim().toLowerCase());
    }

    if (cleanQuery.isNotEmpty) {
      final tokens = cleanQuery
          .split(RegExp(r'\s+'))
          .where((t) => t.isNotEmpty);
      for (final token in tokens) {
        whereClauses.add('search_text LIKE ?');
        whereArgs.add('%$token%');
      }
    }

    final whereSql = whereClauses.isNotEmpty
        ? 'WHERE ${whereClauses.join(' AND ')}'
        : '';

    final orderBySql = cleanQuery.isEmpty
        ? 'ORDER BY adm4 ASC'
        : '''
          ORDER BY
            CASE
              WHEN LOWER(village) = ? OR adm4 = ? THEN 0
              WHEN LOWER(village) LIKE ? THEN 1
              WHEN LOWER(village) LIKE ? THEN 2
              WHEN LOWER(district) LIKE ? THEN 3
              ELSE 4
            END,
            LENGTH(village) ASC,
            village ASC
        ''';

    final queryArgs = <Object?>[
      ...whereArgs,
      if (cleanQuery.isNotEmpty) ...[
        cleanQuery,
        cleanQuery,
        '$cleanQuery%',
        '%$cleanQuery%',
        '%$cleanQuery%',
      ],
      limit,
    ];

    final rows = await db.rawQuery('''
      SELECT adm4, village, district, city, province, lat, lon
      FROM wilayah
      $whereSql
      $orderBySql
      LIMIT ?
    ''', queryArgs);

    return rows.map(_rowToRegionLocation).toList();
  }

  /// Mengambil kandidat baris wilayah berdasarkan nama desa/kecamatan/kota hasil geocoding.
  Future<List<RegionLocation>> findCandidatesByAdminNames({
    String? village,
    String? district,
    String? city,
    int limit = 100,
  }) async {
    final db = await database;
    final cleanVillage = (village ?? '').trim().toLowerCase();
    final cleanDistrict = (district ?? '').trim().toLowerCase();
    final cleanCity = (city ?? '').trim().toLowerCase();

    if (cleanVillage.isNotEmpty) {
      final byVillage = await db.rawQuery(
        '''
        SELECT adm4, village, district, city, province, lat, lon
        FROM wilayah
        WHERE LOWER(village) LIKE ?
        LIMIT ?
        ''',
        ['%$cleanVillage%', limit],
      );
      if (byVillage.isNotEmpty) {
        return byVillage.map(_rowToRegionLocation).toList();
      }
    }

    if (cleanDistrict.isNotEmpty) {
      final byDistrict = await db.rawQuery(
        '''
        SELECT adm4, village, district, city, province, lat, lon
        FROM wilayah
        WHERE LOWER(district) LIKE ?
        LIMIT ?
        ''',
        ['%$cleanDistrict%', limit],
      );
      if (byDistrict.isNotEmpty) {
        return byDistrict.map(_rowToRegionLocation).toList();
      }
    }

    if (cleanCity.isNotEmpty) {
      final byCity = await db.rawQuery(
        '''
        SELECT adm4, village, district, city, province, lat, lon
        FROM wilayah
        WHERE LOWER(city) LIKE ?
        LIMIT ?
        ''',
        ['%$cleanCity%', limit],
      );
      if (byCity.isNotEmpty) {
        return byCity.map(_rowToRegionLocation).toList();
      }
    }

    return const [];
  }

  RegionLocation _rowToRegionLocation(Map<String, Object?> row) {
    return RegionLocation(
      adm4: row['adm4'] as String,
      village: row['village'] as String,
      district: row['district'] as String,
      city: row['city'] as String,
      province: row['province'] as String,
      lat: (row['lat'] as num).toDouble(),
      lon: (row['lon'] as num).toDouble(),
    );
  }
}
