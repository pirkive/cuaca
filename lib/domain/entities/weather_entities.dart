import 'package:flutter/foundation.dart';

import '../../core/constants/weather_codes.dart';
import '../../core/error/app_error.dart';

/// Helper parsing defensif sesuai kontrak data BMKG
double _num(dynamic v, [double fallback = 0.0]) {
  if (v == null) return fallback;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().trim()) ?? fallback;
}

double? _nullableNum(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().trim());
}

int _int(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString().trim()) ?? fallback;
}

String _str(dynamic v, [String fallback = '']) {
  if (v == null) return fallback;
  return v.toString().trim();
}

DateTime _parseDateTime(dynamic v, [DateTime? fallback]) {
  if (v is String && v.trim().isNotEmpty) {
    final normalized = v.trim().replaceFirst(' ', 'T');
    final parsed = DateTime.tryParse(normalized);
    if (parsed != null) return parsed;
  }
  return fallback ?? DateTime.now();
}

@immutable
class WeatherLocation {
  final String adm4;
  final String village; // kelurahan / desa
  final String district; // kecamatan
  final String city; // kotkab
  final String province; // provinsi
  final String timezone; // contoh: +0700 atau Asia/Jakarta
  final double lat;
  final double lon;

  const WeatherLocation({
    required this.adm4,
    required this.village,
    required this.district,
    required this.city,
    required this.province,
    required this.timezone,
    required this.lat,
    required this.lon,
  });

  factory WeatherLocation.fromJson(Map<String, dynamic> json) {
    return WeatherLocation(
      adm4: _str(json['adm4']),
      village: _str(json['desa'], _str(json['kelurahan'], 'Tidak Diketahui')),
      district: _str(json['kecamatan']),
      city: _str(json['kotkab'], _str(json['kota'])),
      province: _str(json['provinsi']),
      timezone: _str(json['timezone'], '+0700'),
      lat: _num(json['lat']),
      lon: _num(json['lon']),
    );
  }

  String get shortCityName {
    return city
        .replaceFirst(
          RegExp(r'^(Kota|Kabupaten|Kab\.)\s+', caseSensitive: false),
          '',
        )
        .trim();
  }

  /// Format judul header Figma: "Palembang (24 Ilir)"
  String get figmaHeaderTitle => '$shortCityName ($village)';

  /// Format pill hero card Figma: "24 Ilir, Palembang"
  String get figmaHeroSubtitle => '$village, $shortCityName';

  /// Format label timezone Indonesia: WIB / WITA / WIT
  String get timezoneLabel {
    if (timezone.contains('+0800') || timezone.contains('Makassar')) {
      return 'WITA';
    }
    if (timezone.contains('+0900') || timezone.contains('Jayapura')) {
      return 'WIT';
    }
    return 'WIB';
  }

  /// Membuat [WeatherLocation] dari entitas lokasi wilayah lokal/favorit.
  factory WeatherLocation.fromRegion({
    required String adm4,
    required String village,
    required String district,
    required String city,
    required String province,
    required double lat,
    required double lon,
  }) {
    final timezone = _inferTimezoneOffset(province: province, lon: lon);
    return WeatherLocation(
      adm4: adm4,
      village: village,
      district: district,
      city: city,
      province: province,
      timezone: timezone,
      lat: lat,
      lon: lon,
    );
  }

  static String _inferTimezoneOffset({
    required String province,
    required double lon,
  }) {
    final prov = province.toLowerCase();
    if (prov.contains('papua') ||
        prov.contains('maluku') ||
        lon >= 127.0) {
      return '+0900';
    }
    if (prov.contains('bali') ||
        prov.contains('nusa tenggara') ||
        prov.contains('sulawesi') ||
        prov.contains('gorontalo') ||
        prov.contains('kalimantan timur') ||
        prov.contains('kalimantan selatan') ||
        prov.contains('kalimantan utara') ||
        lon >= 114.5) {
      return '+0800';
    }
    return '+0700';
  }
}

@immutable
class WeatherSlot {
  final DateTime timeUtc;
  final DateTime timeLocal;
  final double tempC;
  final int humidity;
  final int weatherCode;
  final String weatherDesc;
  final double windSpeedKmh;
  final String windFrom;
  final String windTo;
  final double windDegree;
  final int cloudCoverPct;
  final double? rainMm;
  final String visibilityText;
  final String? imageUrl;

  const WeatherSlot({
    required this.timeUtc,
    required this.timeLocal,
    required this.tempC,
    required this.humidity,
    required this.weatherCode,
    required this.weatherDesc,
    required this.windSpeedKmh,
    required this.windFrom,
    required this.windTo,
    required this.windDegree,
    required this.cloudCoverPct,
    this.rainMm,
    required this.visibilityText,
    this.imageUrl,
  });

  factory WeatherSlot.fromJson(Map<String, dynamic> json) {
    final code = _int(json['weather']);
    final rawDesc = _str(json['weather_desc']);
    return WeatherSlot(
      timeUtc: _parseDateTime(json['utc_datetime']),
      timeLocal: _parseDateTime(json['local_datetime']),
      tempC: _num(json['t']),
      humidity: _int(json['hu']),
      weatherCode: code,
      weatherDesc: rawDesc.isNotEmpty
          ? rawDesc
          : WeatherCodeMapper.getDescription(code),
      windSpeedKmh: _num(json['ws']),
      windFrom: _str(json['wd'], '-'),
      windTo: _str(json['wd_to'], '-'),
      windDegree: _num(json['wd_deg']),
      cloudCoverPct: _int(json['tcc']),
      rainMm: _nullableNum(json['tp']),
      visibilityText: _str(json['vs_text'], '-'),
      imageUrl: json['image'] != null ? _str(json['image']) : null,
    );
  }

  WeatherCategory get category =>
      WeatherCodeMapper.getCategory(weatherCode, timeLocal);

  bool get isDaytime => WeatherCodeMapper.isDaytime(timeLocal);
}

@immutable
class DailyForecastSummary {
  final DateTime date;
  final double minTempC;
  final double maxTempC;
  final int dominantWeatherCode;
  final String dominantWeatherDesc;
  final List<WeatherSlot> slots;

  const DailyForecastSummary({
    required this.date,
    required this.minTempC,
    required this.maxTempC,
    required this.dominantWeatherCode,
    required this.dominantWeatherDesc,
    required this.slots,
  });
}

@immutable
class WeatherForecast {
  final WeatherLocation location;
  final List<WeatherSlot> slots;
  final DateTime analysisDate;
  final DateTime fetchedAt;
  final bool isFromCache;
  final bool isOfflineMode;
  final bool isMockFallback;
  final String? offlineReason;
  final bool isApproximateLocation;

  const WeatherForecast({
    required this.location,
    required this.slots,
    required this.analysisDate,
    required this.fetchedAt,
    this.isFromCache = false,
    this.isOfflineMode = false,
    this.isMockFallback = false,
    this.offlineReason,
    this.isApproximateLocation = false,
  });

  /// Parser utama respons API BMKG prakiraan-cuaca
  factory WeatherForecast.fromBmkgJson(
    Map<String, dynamic> json, {
    DateTime? fetchedAt,
    bool isFromCache = false,
    bool isOfflineMode = false,
    bool isMockFallback = false,
    String? offlineReason,
    bool isApproximateLocation = false,
  }) {
    final dataList = json['data'];
    if (dataList is! List || dataList.isEmpty) {
      throw AppError.notFound();
    }

    final firstEntry = dataList.first;
    if (firstEntry is! Map<String, dynamic>) {
      throw AppError.invalidData();
    }

    final lokasiMap =
        (firstEntry['lokasi'] as Map<String, dynamic>?) ??
        (json['lokasi'] as Map<String, dynamic>?) ??
        <String, dynamic>{};
    final location = WeatherLocation.fromJson(lokasiMap);

    final cuacaRaw = firstEntry['cuaca'];
    final List<WeatherSlot> flattenedSlots = [];
    DateTime? parsedAnalysisDate;

    if (cuacaRaw is List) {
      for (final dayGroup in cuacaRaw) {
        if (dayGroup is List) {
          for (final item in dayGroup) {
            if (item is Map<String, dynamic>) {
              flattenedSlots.add(WeatherSlot.fromJson(item));
              parsedAnalysisDate ??= _parseDateTime(item['analysis_date']);
            }
          }
        } else if (dayGroup is Map<String, dynamic>) {
          flattenedSlots.add(WeatherSlot.fromJson(dayGroup));
          parsedAnalysisDate ??= _parseDateTime(dayGroup['analysis_date']);
        }
      }
    }

    if (flattenedSlots.isEmpty) {
      throw AppError.notFound();
    }

    flattenedSlots.sort((a, b) => a.timeLocal.compareTo(b.timeLocal));

    return WeatherForecast(
      location: location,
      slots: flattenedSlots,
      analysisDate: parsedAnalysisDate ?? DateTime.now(),
      fetchedAt: fetchedAt ?? DateTime.now(),
      isFromCache: isFromCache,
      isOfflineMode: isOfflineMode,
      isMockFallback: isMockFallback,
      offlineReason: offlineReason,
      isApproximateLocation: isApproximateLocation,
    );
  }

  /// Mendapatkan slot cuaca aktif saat ini (atau terdekat ke depan)
  WeatherSlot currentSlot([DateTime? now]) {
    final ref = now ?? DateTime.now();
    for (final slot in slots) {
      if (!slot.timeLocal.isBefore(ref.subtract(const Duration(hours: 2)))) {
        return slot;
      }
    }
    return slots.last;
  }

  /// Mengelompokkan slot menjadi ringkasan harian (untuk Maks/Min hero & 3-hari)
  List<DailyForecastSummary> get dailySummaries {
    final Map<String, List<WeatherSlot>> grouped = {};
    for (final slot in slots) {
      final key =
          '${slot.timeLocal.year}-${slot.timeLocal.month}-${slot.timeLocal.day}';
      grouped.putIfAbsent(key, () => []).add(slot);
    }

    return grouped.values.map((daySlots) {
      double minT = daySlots.first.tempC;
      double maxT = daySlots.first.tempC;
      for (final s in daySlots) {
        if (s.tempC < minT) minT = s.tempC;
        if (s.tempC > maxT) maxT = s.tempC;
      }
      final midSlot = daySlots[daySlots.length ~/ 2];
      return DailyForecastSummary(
        date: DateTime(
          daySlots.first.timeLocal.year,
          daySlots.first.timeLocal.month,
          daySlots.first.timeLocal.day,
        ),
        minTempC: minT,
        maxTempC: maxT,
        dominantWeatherCode: midSlot.weatherCode,
        dominantWeatherDesc: midSlot.weatherDesc,
        slots: daySlots,
      );
    }).toList();
  }

  WeatherForecast copyWith({
    WeatherLocation? location,
    bool? isFromCache,
    bool? isOfflineMode,
    bool? isMockFallback,
    String? offlineReason,
    bool? isApproximateLocation,
  }) {
    return WeatherForecast(
      location: location ?? this.location,
      slots: slots,
      analysisDate: analysisDate,
      fetchedAt: fetchedAt,
      isFromCache: isFromCache ?? this.isFromCache,
      isOfflineMode: isOfflineMode ?? this.isOfflineMode,
      isMockFallback: isMockFallback ?? this.isMockFallback,
      offlineReason: offlineReason ?? this.offlineReason,
      isApproximateLocation:
          isApproximateLocation ?? this.isApproximateLocation,
    );
  }
}
