import 'package:intl/intl.dart';

import '../../domain/entities/location_and_settings.dart';

class WeatherFormatter {
  WeatherFormatter._();

  static const List<String> _daysId = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _monthsShortId = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Format suhu sesuai pengaturan (contoh: "29" tanpa simbol derajat untuk hero besar)
  static String formatTempValue(double tempC, TemperatureUnit unit) {
    final val = unit == TemperatureUnit.fahrenheit
        ? (tempC * 9 / 5) + 32
        : tempC;
    return val.round().toString();
  }

  /// Format suhu lengkap dengan satuan (contoh: "29°C" atau "84°F")
  static String formatTempWithUnit(double tempC, TemperatureUnit unit) {
    final symbol = unit == TemperatureUnit.fahrenheit ? '°F' : '°C';
    return '${formatTempValue(tempC, unit)}$symbol';
  }

  /// Format kecepatan angin sesuai desain Figma (contoh: "18 km/j", "10 knot", "5.0 m/s")
  static String formatWindSpeed(double speedKmh, WindSpeedUnit unit) {
    switch (unit) {
      case WindSpeedUnit.kmh:
        return '${speedKmh.round()} km/j';
      case WindSpeedUnit.knot:
        final knots = speedKmh * 0.539957;
        return '${knots.round()} knot';
      case WindSpeedUnit.ms:
        final ms = speedKmh / 3.6;
        return '${ms.toStringAsFixed(1)} m/s';
    }
  }

  /// Format jam 24-jam (contoh: "13:00")
  static String formatHour(DateTime dt) {
    return DateFormat('HH:mm').format(dt);
  }

  /// Format jam dengan zona waktu (contoh: "13:00 WIB")
  static String formatHourWithZone(DateTime dt, String zoneLabel) {
    return '${formatHour(dt)} $zoneLabel';
  }

  /// Format tanggal hero card Figma (contoh: "Rabu, 14 Des")
  static String formatHeroDate(DateTime dt) {
    final dayName = _daysId[dt.weekday - 1];
    final monthName = _monthsShortId[dt.month - 1];
    return '$dayName, ${dt.day} $monthName';
  }

  /// Label status kelembapan untuk kartu wilayah terpilih di Figma
  static String humidityLabel(int humidity) {
    if (humidity < 45) return 'Kering';
    if (humidity <= 80) return 'Normal';
    return 'Lembap Tinggi';
  }

  /// Format ukuran byte cache menjadi KB / MB untuk halaman Pengaturan
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0.0 KB';
    final kb = bytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(1)} KB';
    }
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(2)} MB';
  }
}
