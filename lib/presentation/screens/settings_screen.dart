import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/weather_formatter.dart';
import '../../domain/entities/location_and_settings.dart';
import '../providers/app_providers.dart';
import '../widgets/app_chrome_widgets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final VoidCallback onSwitchLocationTap;

  const SettingsScreen({super.key, required this.onSwitchLocationTap});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final activeLoc =
        ref.watch(activeLocationProvider).value ??
        const RegionLocation(
          adm4: '16.71.04.1003',
          village: '24 Ilir',
          district: 'Bukit Kecil',
          city: 'Kota Palembang',
          province: 'Sumatera Selatan',
          lat: -2.9896,
          lon: 104.7458,
        );
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();
    final cacheStatsAsync = ref.watch(cacheStatsProvider);
    final favorites = ref.watch(favoritesProvider).value ?? const [];
    final forecast = ref.watch(weatherForecastProvider).value;
    final connectionTest = ref.watch(bmkgConnectionTestProvider);
    final timezoneLabel = forecast?.location.timezoneLabel ?? 'WIB';
    final initials = activeLoc.shortCityName.length >= 2
        ? activeLoc.shortCityName.substring(0, 2).toUpperCase()
        : 'PL';

    final statusSummary = _resolveSyncStatus(
      connectionTest: connectionTest,
      isOfflineMode: forecast?.isOfflineMode ?? false,
      hasForecast: forecast != null,
    );
    final activeCardSubtitle = _resolveActiveLocationSubtitle(
      province: activeLoc.province,
      connectionTest: connectionTest,
      isOfflineMode: forecast?.isOfflineMode ?? false,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. HEADER: Badge PENGATURAN & v1.1.0 + Judul
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: FigmaColors.cyanAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: FigmaColors.cyanAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: const Text(
                  'PENGATURAN',
                  style: TextStyle(
                    color: FigmaColors.cyanAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: FigmaColors.surfaceDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: FigmaColors.borderSubtle),
                ),
                child: const Text(
                  'v1.1.0',
                  style: TextStyle(
                    color: FigmaColors.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Pengaturan & Info',
            style: TextStyle(
              color: FigmaColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Kustomisasi aplikasi & integrasi data BMKG Indonesia',
            style: TextStyle(color: FigmaColors.textSecondary, fontSize: 12),
          ),

          const SizedBox(height: 16),

          // 2. KARTU WILAYAH AKTIF SAAT INI
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: FigmaColors.surfaceDark,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: FigmaColors.borderSubtle),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    gradient: FigmaColors.primaryPillGradient,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              activeLoc.shortCityName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: FigmaColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: FigmaColors.cyanAccent.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'ADM4',
                              style: TextStyle(
                                color: FigmaColors.cyanAccent,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        activeCardSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: FigmaColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: widget.onSwitchLocationTap,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: FigmaColors.surfaceElevated,
                      shape: BoxShape.circle,
                      border: Border.all(color: FigmaColors.borderSubtle),
                    ),
                    child: const Icon(
                      Icons.swap_horiz_rounded,
                      color: FigmaColors.textPrimary,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 3. GROUP 1: TAMPILAN & TEMA
          const Text(
            'TAMPILAN & TEMA',
            style: TextStyle(
              color: FigmaColors.amberAccent,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: FigmaColors.surfaceDark,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: FigmaColors.borderSubtle),
            ),
            child: Column(
              children: [
                // Kapsul Gelap | Terang | Sistem
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: FigmaColors.bgDark.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ThemeOptionPill(
                          icon: Icons.nightlight_round,
                          label: 'Gelap',
                          isSelected:
                              settings.themePreference ==
                              AppThemePreference.dark,
                          enableGlow: settings.atmosphericGlowEnabled,
                          onTap: () => _updateSettings(
                            settings.copyWith(
                              themePreference: AppThemePreference.dark,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: _ThemeOptionPill(
                          icon: Icons.wb_sunny_outlined,
                          label: 'Terang',
                          isSelected:
                              settings.themePreference ==
                              AppThemePreference.light,
                          enableGlow: settings.atmosphericGlowEnabled,
                          onTap: () => _updateSettings(
                            settings.copyWith(
                              themePreference: AppThemePreference.light,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: _ThemeOptionPill(
                          icon: Icons.smartphone_rounded,
                          label: 'Sistem',
                          isSelected:
                              settings.themePreference ==
                              AppThemePreference.auto,
                          enableGlow: settings.atmosphericGlowEnabled,
                          onTap: () => _updateSettings(
                            settings.copyWith(
                              themePreference: AppThemePreference.auto,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),
                Divider(
                  color: FigmaColors.borderSubtle.withValues(alpha: 0.7),
                  height: 1,
                ),
                const SizedBox(height: 14),

                // Switch Efek Cahaya Atmosferik
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Efek Cahaya Atmosferik',
                            style: TextStyle(
                              color: FigmaColors.textPrimary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Frosted glass & pendar radar',
                            style: TextStyle(
                              color: FigmaColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: settings.atmosphericGlowEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: FigmaColors.neonPink,
                      inactiveThumbColor: FigmaColors.textSecondary,
                      inactiveTrackColor: FigmaColors.surfaceElevated,
                      onChanged: (val) => _updateSettings(
                        settings.copyWith(atmosphericGlowEnabled: val),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 4. GROUP 2: SATUAN PENGUKURAN
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SATUAN PENGUKURAN',
                style: TextStyle(
                  color: FigmaColors.cyanAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                'Standar BMKG',
                style: TextStyle(
                  color: FigmaColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: FigmaColors.surfaceDark,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: FigmaColors.borderSubtle),
            ),
            child: Column(
              children: [
                // Satuan Suhu
                Row(
                  children: [
                    const Icon(
                      Icons.thermostat_rounded,
                      color: FigmaColors.amberAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Satuan Suhu',
                        style: TextStyle(
                          color: FigmaColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        final next =
                            settings.temperatureUnit == TemperatureUnit.celsius
                            ? TemperatureUnit.fahrenheit
                            : TemperatureUnit.celsius;
                        _updateSettings(
                          settings.copyWith(temperatureUnit: next),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: FigmaColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: FigmaColors.borderSubtle),
                        ),
                        child: Text(
                          settings.temperatureUnit == TemperatureUnit.celsius
                              ? '°C'
                              : '°F',
                          style: const TextStyle(
                            color: FigmaColors.amberAccent,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                Divider(
                  color: FigmaColors.borderSubtle.withValues(alpha: 0.7),
                  height: 1,
                ),
                const SizedBox(height: 14),

                // Kecepatan Angin (km/jam | knot | m/s)
                Row(
                  children: [
                    const Icon(
                      Icons.air_rounded,
                      color: FigmaColors.cyanAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Kecepatan Angin',
                        style: TextStyle(
                          color: FigmaColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: FigmaColors.bgDark.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          _WindUnitChip(
                            label: 'km/jam',
                            selected:
                                settings.windSpeedUnit == WindSpeedUnit.kmh,
                            onTap: () => _updateSettings(
                              settings.copyWith(
                                windSpeedUnit: WindSpeedUnit.kmh,
                              ),
                            ),
                          ),
                          _WindUnitChip(
                            label: 'knot',
                            selected:
                                settings.windSpeedUnit == WindSpeedUnit.knot,
                            onTap: () => _updateSettings(
                              settings.copyWith(
                                windSpeedUnit: WindSpeedUnit.knot,
                              ),
                            ),
                          ),
                          _WindUnitChip(
                            label: 'm/s',
                            selected:
                                settings.windSpeedUnit == WindSpeedUnit.ms,
                            onTap: () => _updateSettings(
                              settings.copyWith(
                                windSpeedUnit: WindSpeedUnit.ms,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                Divider(
                  color: FigmaColors.borderSubtle.withValues(alpha: 0.7),
                  height: 1,
                ),
                const SizedBox(height: 14),

                // Zona Waktu
                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      color: FigmaColors.neonPink,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Zona Waktu',
                        style: TextStyle(
                          color: FigmaColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: FigmaColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: FigmaColors.borderSubtle),
                      ),
                      child: Text(
                        '$timezoneLabel (UTC+7)',
                        style: const TextStyle(
                          color: FigmaColors.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 5. GROUP 3: SINKRONISASI & CACHE
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'SINKRONISASI & CACHE',
                style: TextStyle(
                  color: FigmaColors.neonPink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Row(
                children: [
                  Icon(Icons.circle, color: statusSummary.color, size: 8),
                  const SizedBox(width: 5),
                  Text(
                    statusSummary.label,
                    style: TextStyle(
                      color: statusSummary.color,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: FigmaColors.surfaceDark,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: FigmaColors.borderSubtle),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Data Tersimpan',
                      style: TextStyle(
                        color: FigmaColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    cacheStatsAsync.when(
                      loading: () => const Text(
                        'Menghitung...',
                        style: TextStyle(
                          color: FigmaColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      error: (_, _) => Text(
                        '${favorites.length} Wilayah ADM4',
                        style: const TextStyle(
                          color: FigmaColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      data: (stats) {
                        final count = stats.cachedCount;
                        final sizeStr = WeatherFormatter.formatBytes(
                          stats.approximateBytes,
                        );
                        return Text(
                          '$count Wilayah ADM4 ($sizeStr)',
                          style: const TextStyle(
                            color: FigmaColors.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _handleClearCache,
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: FigmaColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: FigmaColors.neonCoral.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                color: FigmaColors.neonCoral,
                                size: 17,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Hapus Cache',
                                style: TextStyle(
                                  color: FigmaColors.neonCoral,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: connectionTest.isTesting
                            ? null
                            : _handleTestConnection,
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: FigmaColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: FigmaColors.cyanAccent.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (connectionTest.isTesting)
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: FigmaColors.cyanAccent,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.wifi_tethering_rounded,
                                  color: FigmaColors.cyanAccent,
                                  size: 17,
                                ),
                              const SizedBox(width: 6),
                              Text(
                                connectionTest.isTesting
                                    ? 'Menguji...'
                                    : 'Uji Koneksi BMKG',
                                style: const TextStyle(
                                  color: FigmaColors.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (connectionTest.lastResult != null) ...[
                  const SizedBox(height: 12),
                  _ConnectionTestResultCard(
                    result: connectionTest.lastResult!,
                    testedAt: connectionTest.testedAt,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 6. GROUP 4: SUMBER DATA & TENTANG
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SUMBER DATA & TENTANG',
                style: TextStyle(
                  color: FigmaColors.amberAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                'Resmi',
                style: TextStyle(
                  color: FigmaColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: FigmaColors.surfaceDark,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: FigmaColors.borderSubtle),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: FigmaColors.amberAccent.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_outlined,
                        color: FigmaColors.amberAccent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BMKG Indonesia',
                            style: TextStyle(
                              color: FigmaColors.textPrimary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'api.bmkg.go.id (Data Terbuka)',
                            style: TextStyle(
                              color: FigmaColors.cyanAccent,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: FigmaColors.surfaceElevated,
                        shape: BoxShape.circle,
                        border: Border.all(color: FigmaColors.borderSubtle),
                      ),
                      child: const Icon(
                        Icons.open_in_new_rounded,
                        color: FigmaColors.textSecondary,
                        size: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(
                  color: FigmaColors.borderSubtle.withValues(alpha: 0.7),
                  height: 1,
                ),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: FigmaColors.textSecondary,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Aplikasi Langit Indonesia',
                        style: TextStyle(
                          color: FigmaColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    Text(
                      'v1.1.0 • ADM4 MVP',
                      style: TextStyle(
                        color: FigmaColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // 7. BRANDING FOOTER
          const Center(
            child: Column(
              children: [
                Text(
                  'LANGIT BMKG INDONESIA',
                  style: TextStyle(
                    color: FigmaColors.cyanAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Prakiraan cuaca maritim & daratan berbasis data publik',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: FigmaColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ({String label, Color color}) _resolveSyncStatus({
    required BmkgConnectionTestState connectionTest,
    required bool isOfflineMode,
    required bool hasForecast,
  }) {
    if (connectionTest.isTesting) {
      return (label: 'Menguji...', color: FigmaColors.cyanAccent);
    }
    final result = connectionTest.lastResult;
    if (result != null) {
      return result.isConnected
          ? (
              label: 'Aktif • ${result.latencyMs} ms',
              color: FigmaColors.greenAccent,
            )
          : (label: 'Tidak Terhubung', color: FigmaColors.neonCoral);
    }
    if (isOfflineMode) {
      return (label: 'Mode Offline', color: FigmaColors.amberAccent);
    }
    if (hasForecast) {
      return (label: 'Aktif', color: FigmaColors.greenAccent);
    }
    return (label: 'Siap', color: FigmaColors.textSecondary);
  }

  String _resolveActiveLocationSubtitle({
    required String province,
    required BmkgConnectionTestState connectionTest,
    required bool isOfflineMode,
  }) {
    final result = connectionTest.lastResult;
    if (result != null) {
      return result.isConnected
          ? '$province • Terhubung BMKG (${result.latencyMs} ms)'
          : '$province • Koneksi BMKG terputus';
    }
    return isOfflineMode
        ? '$province • Mode Offline'
        : '$province • Terhubung BMKG';
  }

  Future<void> _updateSettings(UserSettings next) async {
    await ref.read(userSettingsProvider.notifier).updateSettings(next);
  }

  Future<void> _handleClearCache() async {
    await ref.read(weatherRepositoryProvider).clearCache();
    ref.invalidate(cacheStatsProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cache prakiraan cuaca lokal berhasil dibersihkan.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handleTestConnection() async {
    final result = await ref
        .read(bmkgConnectionTestProvider.notifier)
        .runPingTest();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.isConnected
              ? const Color(0xFF065F46)
              : const Color(0xFF7F1D1D),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}

class _ConnectionTestResultCard extends StatelessWidget {
  final ({bool isConnected, int latencyMs, String message}) result;
  final DateTime? testedAt;

  const _ConnectionTestResultCard({
    required this.result,
    this.testedAt,
  });

  @override
  Widget build(BuildContext context) {
    final accent =
        result.isConnected ? FigmaColors.greenAccent : FigmaColors.neonCoral;
    final statusTitle = result.isConnected
        ? 'Status Server BMKG: Aktif'
        : 'Status Server BMKG: Tidak Terhubung';
    final detailText = result.isConnected
        ? 'api.bmkg.go.id • Waktu respons: ${result.latencyMs} ms'
        : result.message;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: FigmaColors.bgDark.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            result.isConnected
                ? Icons.check_circle_outline_rounded
                : Icons.error_outline_rounded,
            color: accent,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusTitle,
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detailText,
                  style: const TextStyle(
                    color: FigmaColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (testedAt != null) ...[
            const SizedBox(width: 8),
            Text(
              WeatherFormatter.formatHour(testedAt!),
              style: const TextStyle(
                color: FigmaColors.textMuted,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThemeOptionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool enableGlow;
  final VoidCallback onTap;

  const _ThemeOptionPill({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.enableGlow,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected ? FigmaColors.primaryPillGradient : null,
          borderRadius: BorderRadius.circular(22),
          boxShadow: isSelected && enableGlow
              ? [
                  BoxShadow(
                    color: FigmaColors.neonPink.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : FigmaColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : FigmaColors.textSecondary,
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WindUnitChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _WindUnitChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          gradient: selected ? FigmaColors.primaryPillGradient : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : FigmaColors.textSecondary,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
