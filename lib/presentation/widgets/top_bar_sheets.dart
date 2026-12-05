import 'package:material_ui/material_ui.dart';

import '../../core/utils/weather_formatter.dart';
import '../../domain/entities/location_and_settings.dart';
import '../../domain/entities/weather_entities.dart';
import 'app_chrome_widgets.dart';

/// Item peringatan dini yang dianalisis dari slot prakiraan BMKG
class _WeatherAlertItem {
  final String title;
  final String description;
  final String timeLabel;
  final Color accentColor;
  final IconData icon;
  final String severity;

  const _WeatherAlertItem({
    required this.title,
    required this.description,
    required this.timeLabel,
    required this.accentColor,
    required this.icon,
    required this.severity,
  });
}

/// 1. Modal Pusat Notifikasi Peringatan Dini Cuaca (Ikon Lonceng)
class WeatherAlertSheet extends StatelessWidget {
  final RegionLocation activeLocation;
  final WeatherForecast? forecast;
  final UserSettings settings;
  final VoidCallback onRefreshTap;

  const WeatherAlertSheet({
    super.key,
    required this.activeLocation,
    required this.forecast,
    required this.settings,
    required this.onRefreshTap,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceElev = FigmaColors.surfaceElev(context);
    final border = FigmaColors.border(context);
    final textPrim = FigmaColors.textPrim(context);
    final textSec = FigmaColors.textSec(context);
    final cyan = FigmaColors.cyan(context);

    final alerts = _analyzeAlerts(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: FigmaColors.neonPink.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: FigmaColors.neonPink,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Peringatan Dini Cuaca',
                        style: TextStyle(
                          color: textPrim,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${activeLocation.village}, ${activeLocation.shortCityName} • ADM4 ${activeLocation.adm4}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textSec,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop();
                    onRefreshTap();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: surfaceElev,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.refresh_rounded, color: cyan, size: 15),
                        const SizedBox(width: 4),
                        Text(
                          'Perbarui',
                          style: TextStyle(
                            color: textPrim,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: alerts.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = alerts[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: surfaceElev,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: item.accentColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: item.accentColor.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            item.icon,
                            color: item.accentColor,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: TextStyle(
                                        color: textPrim,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.accentColor.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      item.severity,
                                      style: TextStyle(
                                        color: item.accentColor,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.description,
                                style: TextStyle(
                                  color: textSec,
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.timeLabel,
                                style: TextStyle(
                                  color: FigmaColors.textMut(context),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_WeatherAlertItem> _analyzeAlerts(BuildContext context) {
    final data = forecast;
    final amber = FigmaColors.amber(context);
    final cyan = FigmaColors.cyan(context);

    if (data == null || data.slots.isEmpty) {
      return [
        _WeatherAlertItem(
          title: 'Menunggu Data Prakiraan BMKG',
          description:
              'Belum ada data prakiraan terbaru untuk dianalisis. Ketuk Perbarui untuk mengambil data.',
          timeLabel: 'Status sinkronisasi',
          accentColor: cyan,
          icon: Icons.cloud_sync_rounded,
          severity: 'INFO',
        ),
      ];
    }

    final tz = data.location.timezoneLabel;
    final upcoming = data.slots.take(8).toList(); // Analisis 24 jam ke depan
    final List<_WeatherAlertItem> results = [];

    // 1. Cek Hujan Lebat / Petir
    final stormSlot = upcoming.cast<WeatherSlot?>().firstWhere(
      (s) =>
          s != null &&
          (s.weatherCode == 63 ||
              s.weatherCode == 95 ||
              s.weatherCode == 97 ||
              (s.rainMm != null && s.rainMm! >= 10)),
      orElse: () => null,
    );
    if (stormSlot != null) {
      results.add(
        _WeatherAlertItem(
          title: 'Waspada ${stormSlot.weatherDesc}',
          description:
              'Terdeteksi potensi ${stormSlot.weatherDesc.toLowerCase()} di wilayah ${activeLocation.village}. Siapkan payung atau hindari aktivitas luar ruangan.',
          timeLabel:
              'Perkiraan pukul ${WeatherFormatter.formatHourWithZone(stormSlot.timeLocal, tz)}',
          accentColor: FigmaColors.neonCoral,
          icon: Icons.thunderstorm_rounded,
          severity: 'WASPADA',
        ),
      );
    }

    // 2. Cek Angin Kencang (>= 25 km/jam)
    final windSlot = upcoming.cast<WeatherSlot?>().firstWhere(
      (s) => s != null && s.windSpeedKmh >= 25,
      orElse: () => null,
    );
    if (windSlot != null) {
      final speedText = WeatherFormatter.formatWindSpeed(
        windSlot.windSpeedKmh,
        settings.windSpeedUnit,
      );
      results.add(
        _WeatherAlertItem(
          title: 'Potensi Angin Kencang',
          description:
              'Kecepatan angin diprakirakan mencapai $speedText dari arah ${windSlot.windFrom}. Berhati-hati saat berkendara.',
          timeLabel:
              'Perkiraan pukul ${WeatherFormatter.formatHourWithZone(windSlot.timeLocal, tz)}',
          accentColor: amber,
          icon: Icons.air_rounded,
          severity: 'SIAGA',
        ),
      );
    }

    // 3. Cek Suhu Panas (>= 34°C)
    final hotSlot = upcoming.cast<WeatherSlot?>().firstWhere(
      (s) => s != null && s.tempC >= 34,
      orElse: () => null,
    );
    if (hotSlot != null) {
      final tempVal = WeatherFormatter.formatTempValue(
        hotSlot.tempC,
        settings.temperatureUnit,
      );
      final unit = settings.temperatureUnit == TemperatureUnit.fahrenheit
          ? '°F'
          : '°C';
      results.add(
        _WeatherAlertItem(
          title: 'Suhu Udara Cukup Terik',
          description:
              'Suhu diprakirakan menyentuh $tempVal$unit. Pastikan asupan cairan cukup dan gunakan pelindung matahari.',
          timeLabel:
              'Perkiraan pukul ${WeatherFormatter.formatHourWithZone(hotSlot.timeLocal, tz)}',
          accentColor: amber,
          icon: Icons.wb_sunny_rounded,
          severity: 'PERHATIAN',
        ),
      );
    }

    // 4. Cek Kelembapan Tinggi (>= 90%)
    final humidSlot = upcoming.cast<WeatherSlot?>().firstWhere(
      (s) => s != null && s.humidity >= 90,
      orElse: () => null,
    );
    if (humidSlot != null) {
      results.add(
        _WeatherAlertItem(
          title: 'Kelembapan Udara Tinggi (${humidSlot.humidity}%)',
          description:
              'Udara cenderung lembap dengan tutupan awan ${humidSlot.cloudCoverPct}%. Berpotensi memicu gerimis lokal.',
          timeLabel:
              'Terpantau pukul ${WeatherFormatter.formatHourWithZone(humidSlot.timeLocal, tz)}',
          accentColor: cyan,
          icon: Icons.water_drop_rounded,
          severity: 'INFO',
        ),
      );
    }

    // Jika tidak ada anomali, tampilkan status aman
    if (results.isEmpty) {
      final cur = data.currentSlot();
      results.add(
        _WeatherAlertItem(
          title: 'Kondisi Cuaca Relatif Aman',
          description:
              'Tidak ada peringatan cuaca ekstrem dalam 24 jam ke depan untuk ${activeLocation.village}. Kondisi saat ini: ${cur.weatherDesc}.',
          timeLabel:
              'Pembaruan terakhir ${WeatherFormatter.formatHourWithZone(data.fetchedAt, tz)}',
          accentColor: FigmaColors.greenAccent,
          icon: Icons.verified_user_rounded,
          severity: 'AMAN',
        ),
      );
    }

    return results;
  }
}

/// 2. Modal Menu Ringkasan Cepat (Ikon 4 Kotak di Kiri Atas)
class QuickSummarySheet extends StatelessWidget {
  final RegionLocation activeLocation;
  final WeatherForecast? forecast;
  final UserSettings settings;
  final VoidCallback onSearchTap;
  final VoidCallback onRefreshTap;
  final ValueChanged<int> onNavigateTab;

  const QuickSummarySheet({
    super.key,
    required this.activeLocation,
    required this.forecast,
    required this.settings,
    required this.onSearchTap,
    required this.onRefreshTap,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceElev = FigmaColors.surfaceElev(context);
    final border = FigmaColors.border(context);
    final textPrim = FigmaColors.textPrim(context);
    final textSec = FigmaColors.textSec(context);
    final cyan = FigmaColors.cyan(context);
    final amber = FigmaColors.amber(context);

    final cur = forecast?.currentSlot();
    final tempText = cur != null
        ? '${WeatherFormatter.formatTempValue(cur.tempC, settings.temperatureUnit)}${settings.temperatureUnit == TemperatureUnit.fahrenheit ? '°F' : '°C'}'
        : '--°';
    final isOffline = forecast?.isOfflineMode ?? false;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Menu Ringkasan Cepat',
              style: TextStyle(
                color: textPrim,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),

            // Kartu Ringkasan Wilayah Aktif
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surfaceElev,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${activeLocation.village}, ${activeLocation.shortCityName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textPrim,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          cur != null
                              ? '${cur.weatherDesc} • Kelembapan ${cur.humidity}%'
                              : 'Memuat data prakiraan BMKG...',
                          style: TextStyle(color: textSec, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.circle,
                              size: 8,
                              color: isOffline
                                  ? amber
                                  : FigmaColors.greenAccent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isOffline
                                  ? 'Mode Offline (Cache Lokal)'
                                  : 'Terhubung API BMKG',
                              style: TextStyle(
                                color: isOffline
                                    ? amber
                                    : FigmaColors.greenAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    tempText,
                    style: TextStyle(
                      color: textPrim,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Grid Pintasan Cepat (2x2)
            Row(
              children: [
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.search_rounded,
                    label: 'Cari Wilayah',
                    accent: cyan,
                    onTap: () {
                      Navigator.of(context).pop();
                      onSearchTap();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.refresh_rounded,
                    label: 'Perbarui Data',
                    accent: FigmaColors.greenAccent,
                    onTap: () {
                      Navigator.of(context).pop();
                      onRefreshTap();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.show_chart_rounded,
                    label: 'Grafik 24 Jam',
                    accent: FigmaColors.neonPink,
                    onTap: () {
                      Navigator.of(context).pop();
                      onNavigateTab(1);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.near_me_outlined,
                    label: 'Peta Lokasi',
                    accent: amber,
                    onTap: () {
                      Navigator.of(context).pop();
                      onNavigateTab(2);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: FigmaColors.surfaceElev(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: FigmaColors.border(context)),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accent, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: FigmaColors.textPrim(context),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}