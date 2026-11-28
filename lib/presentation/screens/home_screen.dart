import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/weather_codes.dart';
import '../../core/error/app_error.dart';
import '../../core/utils/weather_formatter.dart';
import '../../domain/entities/location_and_settings.dart';
import '../../domain/entities/weather_entities.dart';
import '../providers/app_providers.dart';
import '../widgets/app_chrome_widgets.dart';
import '../widgets/weather_slot_detail_modal.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final VoidCallback onNavigateToGrafik;

  const HomeScreen({super.key, required this.onNavigateToGrafik});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedSlotIndex = 0;

  @override
  Widget build(BuildContext context) {
    final forecastAsync = ref.watch(weatherForecastProvider);
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();

    return forecastAsync.when(
      loading: () => const _HomeLoadingSkeleton(),
      error: (err, _) {
        final message = err is AppError
            ? err.message
            : 'Gagal memuat data prakiraan cuaca BMKG.';
        return _HomeErrorView(
          message: message,
          onRetry: () => ref.invalidate(weatherForecastProvider),
        );
      },
      data: (forecast) {
        final slots = forecast.slots;
        final safeIndex = _selectedSlotIndex < slots.length
            ? _selectedSlotIndex
            : 0;
        final activeSlot = slots[safeIndex];
        final dailyList = forecast.dailySummaries;
        final todaySummary = dailyList.isNotEmpty ? dailyList.first : null;
        final unitSymbol =
            settings.temperatureUnit == TemperatureUnit.fahrenheit
            ? '°F'
            : '°C';

        return RefreshIndicator(
          color: FigmaColors.neonPink,
          backgroundColor: FigmaColors.surfaceDark,
          onRefresh: () async {
            final refreshed = await ref
                .read(weatherForecastProvider.notifier)
                .refreshManual();
            if (!refreshed && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Data masih terbaru. Tunggu sebentar sebelum refresh ulang.',
                  ),
                  duration: Duration(seconds: 2),
                ),
              );
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (forecast.isFromCache)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: FigmaColors.surfaceDark,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: FigmaColors.amberAccent.withValues(
                            alpha: 0.35,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.offline_bolt_rounded,
                            color: FigmaColors.amberAccent,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Mode Offline • Menampilkan data tersimpan (${WeatherFormatter.formatHourWithZone(forecast.fetchedAt, forecast.location.timezoneLabel)})',
                              style: const TextStyle(
                                color: FigmaColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // 1. HERO CARD GRADIEN UNGU-PINK SESUAI FIGMA
                _HeroWeatherCard(
                  forecast: forecast,
                  slot: activeSlot,
                  todaySummary: todaySummary,
                  settings: settings,
                  unitSymbol: unitSymbol,
                ),

                const SizedBox(height: 22),

                // 2. KONDISI SAAT INI HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Kondisi Saat Ini',
                      style: TextStyle(
                        color: FigmaColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Update ${WeatherFormatter.formatHourWithZone(activeSlot.timeLocal, forecast.location.timezoneLabel)}',
                      style: const TextStyle(
                        color: FigmaColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 3. GRID 2x2 METRIK SAAT INI
                Row(
                  children: [
                    Expanded(
                      child: _CurrentMetricPillCard(
                        icon: Icons.water_drop_outlined,
                        iconColor: FigmaColors.cyanAccent,
                        label: 'Kelembapan',
                        value: '${activeSlot.humidity}%',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CurrentMetricPillCard(
                        icon: Icons.air_rounded,
                        iconColor: FigmaColors.cyanAccent,
                        label: 'Angin',
                        value: WeatherFormatter.formatWindSpeed(
                          activeSlot.windSpeedKmh,
                          settings.windSpeedUnit,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _CurrentMetricPillCard(
                        icon: Icons.cloud_outlined,
                        iconColor: FigmaColors.neonPink,
                        label: 'Tutupan Awan',
                        value: '${activeSlot.cloudCoverPct}%',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CurrentMetricPillCard(
                        icon: Icons.visibility_outlined,
                        iconColor: FigmaColors.amberAccent,
                        label: 'Jarak Pandang',
                        value: activeSlot.visibilityText,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // 4. PRAKIRAAN TIAP JAM HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Prakiraan Tiap Jam',
                      style: TextStyle(
                        color: FigmaColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    GestureDetector(
                      onTap: widget.onNavigateToGrafik,
                      child: const Row(
                        children: [
                          Text(
                            'Hari Ini',
                            style: TextStyle(
                              color: FigmaColors.neonPink,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: FigmaColors.neonPink,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 5. HORIZONTAL HOURLY CAPSULE STRIP
                SizedBox(
                  height: 128,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: slots.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final item = slots[index];
                      final isSelected = index == safeIndex;

                      return GestureDetector(
                        onTap: () {
                          setState(() => _selectedSlotIndex = index);
                          showWeatherSlotDetailModal(
                            context: context,
                            slot: item,
                            timezoneLabel: forecast.location.timezoneLabel,
                            settings: settings,
                          );
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 74,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? FigmaColors.surfaceElevated
                                : FigmaColors.surfaceDark,
                            borderRadius: BorderRadius.circular(36),
                            border: Border.all(
                              color: isSelected
                                  ? FigmaColors.neonPink
                                  : FigmaColors.borderSubtle,
                              width: isSelected ? 1.5 : 1,
                            ),
                            boxShadow:
                                isSelected && settings.atmosphericGlowEnabled
                                ? [
                                    BoxShadow(
                                      color: FigmaColors.neonPink.withValues(
                                        alpha: 0.25,
                                      ),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                WeatherFormatter.formatHour(item.timeLocal),
                                style: TextStyle(
                                  color: isSelected
                                      ? FigmaColors.neonPink
                                      : FigmaColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Icon(
                                _miniWeatherIcon(item),
                                color: _miniWeatherIconColor(item),
                                size: 22,
                              ),
                              Text(
                                '${WeatherFormatter.formatTempValue(item.tempC, settings.temperatureUnit)}°',
                                style: const TextStyle(
                                  color: FigmaColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _miniWeatherIcon(WeatherSlot slot) {
    switch (slot.category) {
      case WeatherCategory.clearDay:
        return Icons.wb_sunny_outlined;
      case WeatherCategory.night:
        return Icons.nightlight_round;
      case WeatherCategory.cloudy:
        return (slot.weatherCode == 1 || slot.weatherCode == 2)
            ? Icons.wb_sunny_outlined
            : Icons.cloud_outlined;
      case WeatherCategory.rain:
        return Icons.grain_rounded;
      case WeatherCategory.thunderstorm:
        return Icons.thunderstorm_outlined;
      case WeatherCategory.hazeFog:
        return Icons.foggy;
    }
  }

  Color _miniWeatherIconColor(WeatherSlot slot) {
    switch (slot.category) {
      case WeatherCategory.clearDay:
        return FigmaColors.amberAccent;
      case WeatherCategory.night:
        return FigmaColors.textSecondary;
      case WeatherCategory.cloudy:
        return (slot.weatherCode == 1 || slot.weatherCode == 2)
            ? FigmaColors.amberAccent
            : FigmaColors.textSecondary;
      case WeatherCategory.rain:
        return FigmaColors.cyanAccent;
      case WeatherCategory.thunderstorm:
        return FigmaColors.neonPink;
      case WeatherCategory.hazeFog:
        return FigmaColors.textSecondary;
    }
  }
}

class _HeroWeatherCard extends StatelessWidget {
  final WeatherForecast forecast;
  final WeatherSlot slot;
  final DailyForecastSummary? todaySummary;
  final UserSettings settings;
  final String unitSymbol;

  const _HeroWeatherCard({
    required this.forecast,
    required this.slot,
    required this.todaySummary,
    required this.settings,
    required this.unitSymbol,
  });

  @override
  Widget build(BuildContext context) {
    final maxStr = todaySummary != null
        ? '${WeatherFormatter.formatTempValue(todaySummary!.maxTempC, settings.temperatureUnit)}°'
        : '--°';
    final minStr = todaySummary != null
        ? '${WeatherFormatter.formatTempValue(todaySummary!.minTempC, settings.temperatureUnit)}°'
        : '--°';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        gradient: FigmaColors.heroCardGradient,
        borderRadius: BorderRadius.circular(32),
        boxShadow: settings.atmosphericGlowEnabled
            ? [
                BoxShadow(
                  color: FigmaColors.neonPurple.withValues(alpha: 0.35),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          // Location Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: FigmaColors.amberAccent,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    forecast.location.figmaHeroSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Mini Sun/Weather Icon di atas suhu besar
          const Icon(
            Icons.wb_sunny_outlined,
            color: FigmaColors.amberAccent,
            size: 26,
          ),

          const SizedBox(height: 4),

          // Suhu Raksasa + Satuan Kuning
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                WeatherFormatter.formatTempValue(
                  slot.tempC,
                  settings.temperatureUnit,
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 72,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                  letterSpacing: -2,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 2),
                child: Text(
                  unitSymbol,
                  style: const TextStyle(
                    color: FigmaColors.amberAccent,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Deskripsi Cuaca
          Text(
            slot.weatherDesc,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 6),

          // Tanggal & Maks/Min
          Text(
            '${WeatherFormatter.formatHeroDate(slot.timeLocal)}  •  Maks: $maxStr Min: $minStr',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentMetricPillCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _CurrentMetricPillCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: FigmaColors.surfaceDark,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: FigmaColors.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FigmaColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FigmaColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeLoadingSkeleton extends StatelessWidget {
  const _HomeLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            height: 240,
            decoration: BoxDecoration(
              color: FigmaColors.surfaceDark,
              borderRadius: BorderRadius.circular(32),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 70,
                  decoration: BoxDecoration(
                    color: FigmaColors.surfaceDark,
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 70,
                  decoration: BoxDecoration(
                    color: FigmaColors.surfaceDark,
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _HomeErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: FigmaColors.neonPink,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: FigmaColors.textPrimary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: FigmaColors.neonPink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
