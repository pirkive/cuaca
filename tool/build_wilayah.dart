import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// Membangun database SQLite wilayah Indonesia (`assets/data/wilayah.sqlite`)
/// dari dataset SQL `data/raw/wilayah.sql` (repositori `cahyadsn/wilayah`).
void main() {
  final inputFile = File('data/raw/wilayah.sql');
  if (!inputFile.existsSync()) {
    stderr.writeln(
      'File ${inputFile.path} tidak ditemukan. '
      'Unduh dataset wilayah.sql ke data/raw/ terlebih dahulu.',
    );
    exit(1);
  }

  stdout.writeln('Membaca ${inputFile.path}...');
  final sqlContent = inputFile.readAsStringSync();

  final provinces = <String, String>{}; // kode panjang 2  (mis. 16)
  final cities = <String, String>{}; // kode panjang 5  (mis. 16.71)
  final districts = <String, String>{}; // kode panjang 8  (mis. 16.71.04)
  final villages = <({String kode, String nama})>[]; // kode panjang 13 (adm4)

  for (final pair in _extractKodeNamaPairs(sqlContent)) {
    final kode = pair.kode.trim();
    final nama = pair.nama.trim();

    switch (kode.length) {
      case 2:
        provinces[kode] = nama;
      case 5:
        cities[kode] = nama;
      case 8:
        districts[kode] = nama;
      case 13:
        villages.add((kode: kode, nama: nama));
    }
  }

  if (villages.isEmpty) {
    stderr.writeln(
      'Tidak ada entri kelurahan/desa (adm4) yang berhasil diparsing dari '
      '${inputFile.path}.',
    );
    exit(1);
  }

  stdout.writeln(
    'Terbaca: ${provinces.length} provinsi, ${cities.length} kab/kota, '
    '${districts.length} kecamatan, ${villages.length} kelurahan/desa.',
  );

  final outputFile = File('assets/data/wilayah.sqlite');
  outputFile.parent.createSync(recursive: true);
  if (outputFile.existsSync()) {
    outputFile.deleteSync();
  }

  final db = sqlite3.open(outputFile.path);
  try {
    db.execute('''
      CREATE TABLE wilayah (
        adm4 TEXT PRIMARY KEY,
        village TEXT NOT NULL,
        district TEXT NOT NULL,
        city TEXT NOT NULL,
        province TEXT NOT NULL,
        lat REAL NOT NULL DEFAULT 0.0,
        lon REAL NOT NULL DEFAULT 0.0,
        search_text TEXT NOT NULL
      );
    ''');

    // Insert dalam satu transaksi agar ~83.000 baris selesai dalam beberapa detik.
    db.execute('BEGIN TRANSACTION;');
    final stmt = db.prepare('''
      INSERT INTO wilayah (
        adm4, village, district, city, province, lat, lon, search_text
      ) VALUES (?, ?, ?, ?, ?, 0.0, 0.0, ?);
    ''');

    try {
      for (final v in villages) {
        final provCode = v.kode.substring(0, 2);
        final cityCode = v.kode.substring(0, 5);
        final distCode = v.kode.substring(0, 8);

        final province = provinces[provCode] ?? '';
        final city = cities[cityCode] ?? '';
        final district = districts[distCode] ?? '';
        final village = v.nama;
        final searchText =
            '$village $district $city $province ${v.kode}'.toLowerCase();

        stmt.execute([
          v.kode,
          village,
          district,
          city,
          province,
          searchText,
        ]);
      }
      db.execute('COMMIT;');
    } catch (e) {
      db.execute('ROLLBACK;');
      rethrow;
    } finally {
      stmt.close();
    }

    stdout.writeln('Membuat index pencarian...');
    db.execute('CREATE INDEX idx_wilayah_village ON wilayah(village);');
    db.execute('CREATE INDEX idx_wilayah_district ON wilayah(district);');
    db.execute('CREATE INDEX idx_wilayah_search ON wilayah(search_text);');
    db.execute('VACUUM;');
  } finally {
    db.close();
  }

  final sizeMb = (outputFile.lengthSync() / (1024 * 1024)).toStringAsFixed(2);
  stdout.writeln('Selesai! File dibuat di ${outputFile.path} ($sizeMb MB).');
}

/// Mengekstrak pasangan ('kode', 'nama') dari perintah INSERT INTO wilayah.
Iterable<({String kode, String nama})> _extractKodeNamaPairs(String sql) sync* {
  final kodeRegex = RegExp(r'^\d{2}(?:\.\d{2}){0,2}(?:\.\d{4})?$');
  final tupleRegex = RegExp(
    r"\(\s*'([\d.]+)'\s*,\s*'((?:[^']|'')*)'\s*\)",
  );

  for (final rawLine in sql.split('\n')) {
    final line = rawLine.trim();
    if (!line.startsWith('(')) continue;
    for (final match in tupleRegex.allMatches(line)) {
      final kode = match.group(1)!;
      if (!kodeRegex.hasMatch(kode)) continue;
      final nama = match.group(2)!.replaceAll("''", "'");
      yield (kode: kode, nama: nama);
    }
  }
}
