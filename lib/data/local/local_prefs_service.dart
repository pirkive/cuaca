import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/location_and_settings.dart';

class LocalPrefsService {
  static const String _keyOnboardingDone = 'onboarding_done';
  static const String _keyActiveLocation = 'active_location';
  static const String _keyAutoDetect = 'setting_auto_detect';
  static const String _keyThemePref = 'setting_theme_pref';
  static const String _keyAtmosphericGlow = 'setting_atmospheric_glow';
  static const String _keyTempUnit = 'setting_temp_unit';
  static const String _keyWindUnit = 'setting_wind_unit';

  /// Default lokasi awal Palembang (24 Ilir) sesuai Figma
  static const RegionLocation defaultLocation = RegionLocation(
    adm4: '16.71.04.1003',
    village: '24 Ilir',
    district: 'Bukit Kecil',
    city: 'Kota Palembang',
    province: 'Sumatera Selatan',
    lat: -2.9896,
    lon: 104.7458,
    isPrimary: true,
  );

  Future<bool> isOnboardingDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboardingDone) ?? false;
  }

  Future<void> setOnboardingDone(bool done) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingDone, done);
  }

  Future<RegionLocation> getActiveLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyActiveLocation);
    if (raw == null || raw.isEmpty) {
      return defaultLocation;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return RegionLocation.fromJson(decoded);
    } catch (_) {
      await prefs.remove(_keyActiveLocation);
      return defaultLocation;
    }
  }

  Future<bool> saveActiveLocation(RegionLocation location) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.setString(_keyActiveLocation, jsonEncode(location.toJson()));
  }

  Future<UserSettings> getUserSettings() async {
    final prefs = await SharedPreferences.getInstance();

    final autoDetect = prefs.getBool(_keyAutoDetect) ?? true;
    final glow = prefs.getBool(_keyAtmosphericGlow) ?? true;

    final themeName = prefs.getString(_keyThemePref);
    final themePref = AppThemePreference.values.firstWhere(
      (e) => e.name == themeName,
      orElse: () => AppThemePreference.dark,
    );

    final tempName = prefs.getString(_keyTempUnit);
    final tempUnit = TemperatureUnit.values.firstWhere(
      (e) => e.name == tempName,
      orElse: () => TemperatureUnit.celsius,
    );

    final windName = prefs.getString(_keyWindUnit);
    final windUnit = WindSpeedUnit.values.firstWhere(
      (e) => e.name == windName,
      orElse: () => WindSpeedUnit.kmh,
    );

    return UserSettings(
      autoDetectLocation: autoDetect,
      themePreference: themePref,
      atmosphericGlowEnabled: glow,
      temperatureUnit: tempUnit,
      windSpeedUnit: windUnit,
    );
  }

  Future<bool> saveUserSettings(UserSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyAutoDetect, settings.autoDetectLocation);
      await prefs.setString(_keyThemePref, settings.themePreference.name);
      await prefs.setBool(_keyAtmosphericGlow, settings.atmosphericGlowEnabled);
      await prefs.setString(_keyTempUnit, settings.temperatureUnit.name);
      await prefs.setString(_keyWindUnit, settings.windSpeedUnit.name);
      return true;
    } catch (_) {
      return false;
    }
  }
}
