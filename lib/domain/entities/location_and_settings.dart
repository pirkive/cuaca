import 'package:flutter/foundation.dart';

enum LocationConfidence { high, low, manual }

@immutable
class RegionLocation {
  final String adm4;
  final String village; // kelurahan / desa
  final String district; // kecamatan
  final String city; // kotkab
  final String province; // provinsi
  final double lat;
  final double lon;
  final LocationConfidence confidence;
  final bool isPrimary; // untuk badge "LOKASI UTAMA" di Favorit
  final double? cachedTempC;
  final int? cachedWeatherCode;
  final int? cachedHumidity;
  final double? cachedWindSpeedKmh;
  final int? cachedCloudCoverPct;

  const RegionLocation({
    required this.adm4,
    required this.village,
    required this.district,
    required this.city,
    required this.province,
    required this.lat,
    required this.lon,
    this.confidence = LocationConfidence.high,
    this.isPrimary = false,
    this.cachedTempC,
    this.cachedWeatherCode,
    this.cachedHumidity,
    this.cachedWindSpeedKmh,
    this.cachedCloudCoverPct,
  });

  String get shortCityName {
    return city
        .replaceFirst(
          RegExp(r'^(Kota|Kabupaten|Kab\.)\s+', caseSensitive: false),
          '',
        )
        .trim();
  }

  String get displayName => '$village, $shortCityName';
  String get fullSubtitle => '$district, $city, $province';

  RegionLocation copyWith({
    LocationConfidence? confidence,
    bool? isPrimary,
    double? cachedTempC,
    int? cachedWeatherCode,
    int? cachedHumidity,
    double? cachedWindSpeedKmh,
    int? cachedCloudCoverPct,
  }) {
    return RegionLocation(
      adm4: adm4,
      village: village,
      district: district,
      city: city,
      province: province,
      lat: lat,
      lon: lon,
      confidence: confidence ?? this.confidence,
      isPrimary: isPrimary ?? this.isPrimary,
      cachedTempC: cachedTempC ?? this.cachedTempC,
      cachedWeatherCode: cachedWeatherCode ?? this.cachedWeatherCode,
      cachedHumidity: cachedHumidity ?? this.cachedHumidity,
      cachedWindSpeedKmh: cachedWindSpeedKmh ?? this.cachedWindSpeedKmh,
      cachedCloudCoverPct: cachedCloudCoverPct ?? this.cachedCloudCoverPct,
    );
  }

  Map<String, dynamic> toJson() => {
    'adm4': adm4,
    'village': village,
    'district': district,
    'city': city,
    'province': province,
    'lat': lat,
    'lon': lon,
    'confidence': confidence.name,
    'isPrimary': isPrimary,
  };

  factory RegionLocation.fromJson(Map<String, dynamic> json) {
    return RegionLocation(
      adm4: json['adm4'] as String? ?? '',
      village: json['village'] as String? ?? '',
      district: json['district'] as String? ?? '',
      city: json['city'] as String? ?? '',
      province: json['province'] as String? ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
      lon: (json['lon'] as num?)?.toDouble() ?? 0.0,
      confidence: LocationConfidence.values.firstWhere(
        (e) => e.name == json['confidence'],
        orElse: () => LocationConfidence.high,
      ),
      isPrimary: json['isPrimary'] as bool? ?? false,
    );
  }
}

enum TemperatureUnit { celsius, fahrenheit }

enum WindSpeedUnit { kmh, knot, ms }

enum AppThemePreference { auto, dark, light }

@immutable
class UserSettings {
  final bool autoDetectLocation;
  final AppThemePreference themePreference;
  final bool atmosphericGlowEnabled; // switch "Efek Cahaya Atmosferik"
  final TemperatureUnit temperatureUnit;
  final WindSpeedUnit windSpeedUnit;

  const UserSettings({
    this.autoDetectLocation = true,
    this.themePreference = AppThemePreference.dark,
    this.atmosphericGlowEnabled = true,
    this.temperatureUnit = TemperatureUnit.celsius,
    this.windSpeedUnit = WindSpeedUnit.kmh,
  });

  UserSettings copyWith({
    bool? autoDetectLocation,
    AppThemePreference? themePreference,
    bool? atmosphericGlowEnabled,
    TemperatureUnit? temperatureUnit,
    WindSpeedUnit? windSpeedUnit,
  }) {
    return UserSettings(
      autoDetectLocation: autoDetectLocation ?? this.autoDetectLocation,
      themePreference: themePreference ?? this.themePreference,
      atmosphericGlowEnabled:
          atmosphericGlowEnabled ?? this.atmosphericGlowEnabled,
      temperatureUnit: temperatureUnit ?? this.temperatureUnit,
      windSpeedUnit: windSpeedUnit ?? this.windSpeedUnit,
    );
  }
}
