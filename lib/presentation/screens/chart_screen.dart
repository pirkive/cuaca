import 'dart:math' as math;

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

class ChartScreen extends ConsumerStatefulWidget {
  final VoidCallback onBackToHome;

  const ChartScreen({super.key, required this.onBackToHome});

  @override
  ConsumerState<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends ConsumerState<ChartScreen> {
  int _selectedDayIndex = 0; // 0 = Hari Ini, 1 = Besok
  int _highlightedPointIndex = 0;
  bool _isRefreshing = false;

  Future<void> _handleManualRefresh(BuildContext context) async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      final ok = await ref
          .read(weatherForecastProvider.notifier)
          .refreshManual();
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data cuaca masih terbaru.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final forecastAsync = ref.watch(weatherForecastProvider);
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();

    return forecastAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: FigmaColors.neonPink),
      ),
      error: (err, _) {
        final msg = err is AppError
            ? err.message
            : 'Gagal memuat data grafik cuaca BMKG.';
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  msg,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: FigmaColors.textPrimary),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => ref.invalidate(weatherForecastProvider),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        );
      },
      data: (forecast) {
        final dailies = forecast.dailySummaries;
        final safeDayIdx = _selectedDayIndex < dailies.length
            ? _selectedDayIndex
            : 0;
        final selectedDaily = dailies.isNotEmpty ? dailies[safeDayIdx] : null;
        final daySlots = selectedDaily?.slots ?? forecast.slots;

        double maxTemp = daySlots.first.tempC;
        double minTemp = daySlots.first.tempC;
        int maxIdx = 0;
        for (int i = 0; i < daySlots.length; i++) {
          if (daySlots[i].tempC > maxTemp) {
            maxTemp = daySlots[i].tempC;
            maxIdx = i;
          }
          if (daySlots[i].tempC < minTemp) {
            minTemp = daySlots[i].tempC;
          }
        }

        final activeChartIdx = _highlightedPointIndex < daySlots.length
            ? _highlightedPointIndex
            : maxIdx;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. SUB-HEADER: Tombol Back | Grafik Cuaca + Lokasi | Tombol Refresh
              Row(
                children: [
                  _RoundActionButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: widget.onBackToHome,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Grafik Cuaca',
                          style: TextStyle(
                            color: FigmaColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: FigmaColors.cyanAccent,
                              size: 13,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                forecast.location.figmaHeroSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: FigmaColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _RoundActionButton(
                    icon: Icons.refresh_rounded,
                    isLoading: _isRefreshing,
                    onTap: () => _handleManualRefresh(context),
                  ),
                ],
              ),

              if (forecast.isOfflineMode) ...[
                const SizedBox(height: 12),
                OfflineModeBanner(
                  forecast: forecast,
                  isRetrying: _isRefreshing,
                  onRetry: () => _handleManualRefresh(context),
                ),
              ],

              const SizedBox(height: 16),

              // 2. TOGGLE PILL: Hari Ini | Besok
              Container(
                width: 220,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: FigmaColors.surfaceDark,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: FigmaColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _DaySegmentPill(
                        label: 'Hari Ini',
                        isSelected: safeDayIdx == 0,
                        enableGlow: settings.atmosphericGlowEnabled,
                        onTap: () => setState(() {
                          _selectedDayIndex = 0;
                          _highlightedPointIndex = 0;
                        }),
                      ),
                    ),
                    Expanded(
                      child: _DaySegmentPill(
                        label: 'Besok',
                        isSelected: safeDayIdx == 1,
                        enableGlow: settings.atmosphericGlowEnabled,
                        onTap: dailies.length > 1
                            ? () => setState(() {
                                _selectedDayIndex = 1;
                                _highlightedPointIndex = 0;
                              })
                            : null,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3. KARTU PROFIL SUHU 24 JAM + GRAFIK KURVA HALUS
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: FigmaColors.surfaceDark,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: FigmaColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'PROFIL SUHU 24 JAM',
                                style: TextStyle(
                                  color: FigmaColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '${WeatherFormatter.formatTempValue(maxTemp, settings.temperatureUnit)}°',
                                    style: const TextStyle(
                                      color: FigmaColors.textPrimary,
                                      fontSize: 40,
                                      fontWeight: FontWeight.w700,
                                      height: 1.0,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Maksimal',
                                    style: TextStyle(
                                      color: FigmaColors.neonPink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: FigmaColors.bgDark.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: FigmaColors.borderSubtle),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'Minimum',
                                style: TextStyle(
                                  color: FigmaColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${WeatherFormatter.formatTempValue(minTemp, settings.temperatureUnit)}°',
                                style: const TextStyle(
                                  color: FigmaColors.cyanAccent,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Area Kurva Grafik Suhu
                    SizedBox(
                      height: 145,
                      width: double.infinity,
                      child: GestureDetector(
                        onTapDown: (details) {
                          if (daySlots.isEmpty) return;
                          final boxWidth =
                              MediaQuery.of(context).size.width - 72;
                          final step =
                              boxWidth / math.max(1, daySlots.length - 1);
                          final tappedIndex = (details.localPosition.dx / step)
                              .round()
                              .clamp(0, daySlots.length - 1);
                          setState(() => _highlightedPointIndex = tappedIndex);
                        },
                        child: CustomPaint(
                          painter: _TemperatureCurvePainter(
                            slots: daySlots,
                            unit: settings.temperatureUnit,
                            highlightedIndex: activeChartIdx,
                            enableGlow: settings.atmosphericGlowEnabled,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),
                    Divider(
                      color: FigmaColors.borderSubtle.withValues(alpha: 0.7),
                      height: 1,
                    ),
                    const SizedBox(height: 10),

                    // Label Jam Bawah Grafik
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(daySlots.length, (idx) {
                        final isHighlighted = idx == activeChartIdx;
                        return GestureDetector(
                          onTap: () =>
                              setState(() => _highlightedPointIndex = idx),
                          child: Text(
                            WeatherFormatter.formatHour(
                              daySlots[idx].timeLocal,
                            ),
                            style: TextStyle(
                              color: isHighlighted
                                  ? FigmaColors.textPrimary
                                  : FigmaColors.textSecondary,
                              fontSize: 11,
                              fontWeight: isHighlighted
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 4. HEADER PRAKIRAAN TIAP WAKTU
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Prakiraan Tiap Waktu',
                    style: TextStyle(
                      color: FigmaColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    forecast.location.timezoneLabel,
                    style: const TextStyle(
                      color: FigmaColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // 5. DAFTAR SLOT WAKTU VERTIKAL
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: daySlots.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final slot = daySlots[index];
                  final isMinTemp = slot.tempC == minTemp;
                  final accent = _slotAccentColor(slot);

                  return GestureDetector(
                    onTap: () {
                      setState(() => _highlightedPointIndex = index);
                      showWeatherSlotDetailModal(
                        context: context,
                        slot: slot,
                        timezoneLabel: forecast.location.timezoneLabel,
                        settings: settings,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: FigmaColors.surfaceDark,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: index == activeChartIdx
                              ? FigmaColors.neonPink.withValues(alpha: 0.45)
                              : FigmaColors.borderSubtle,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _slotIcon(slot),
                              color: accent,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  WeatherFormatter.formatHour(slot.timeLocal),
                                  style: const TextStyle(
                                    color: FigmaColors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  slot.weatherDesc,
                                  style: const TextStyle(
                                    color: FigmaColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            WeatherFormatter.formatTempWithUnit(
                              slot.tempC,
                              settings.temperatureUnit,
                            ),
                            style: TextStyle(
                              color: isMinTemp
                                  ? FigmaColors.cyanAccent
                                  : FigmaColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              // 6. FOOTER VERIFIKASI BMKG
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: FigmaColors.surfaceDark,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: FigmaColors.borderSubtle),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      color: FigmaColors.cyanAccent,
                      size: 22,
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Data resmi bersumber langsung dari stasiun meteorologi BMKG.',
                        style: TextStyle(
                          color: FigmaColors.textSecondary,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _slotIcon(WeatherSlot slot) {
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

  Color _slotAccentColor(WeatherSlot slot) {
    switch (slot.category) {
      case WeatherCategory.clearDay:
        return FigmaColors.neonPink;
      case WeatherCategory.night:
        return FigmaColors.neonPink;
      case WeatherCategory.cloudy:
        return (slot.weatherCode == 1 || slot.weatherCode == 2)
            ? FigmaColors.neonPink
            : FigmaColors.textSecondary;
      case WeatherCategory.rain:
        return FigmaColors.cyanAccent;
      case WeatherCategory.thunderstorm:
        return FigmaColors.amberAccent;
      case WeatherCategory.hazeFog:
        return FigmaColors.cyanAccent;
    }
  }
}

class _RoundActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isLoading;

  const _RoundActionButton({
    required this.icon,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: FigmaColors.surfaceDark,
          shape: BoxShape.circle,
          border: Border.all(color: FigmaColors.borderSubtle),
        ),
        child: isLoading
            ? const Padding(
                padding: EdgeInsets.all(10),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: FigmaColors.cyanAccent,
                ),
              )
            : Icon(icon, color: FigmaColors.textPrimary, size: 18),
      ),
    );
  }
}

class _DaySegmentPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool enableGlow;
  final VoidCallback? onTap;

  const _DaySegmentPill({
    required this.label,
    required this.isSelected,
    required this.enableGlow,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          gradient: isSelected ? FigmaColors.primaryPillGradient : null,
          borderRadius: BorderRadius.circular(20),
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
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? Colors.white
                  : (onTap == null
                        ? FigmaColors.textMuted
                        : FigmaColors.textSecondary),
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _TemperatureCurvePainter extends CustomPainter {
  final List<WeatherSlot> slots;
  final TemperatureUnit unit;
  final int highlightedIndex;
  final bool enableGlow;

  _TemperatureCurvePainter({
    required this.slots,
    required this.unit,
    required this.highlightedIndex,
    required this.enableGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (slots.isEmpty) return;

    const topPad = 24.0;
    const bottomPad = 14.0;
    final usableHeight = size.height - topPad - bottomPad;

    double minT = slots.first.tempC;
    double maxT = slots.first.tempC;
    for (final s in slots) {
      if (s.tempC < minT) minT = s.tempC;
      if (s.tempC > maxT) maxT = s.tempC;
    }
    final range = math.max(1.0, maxT - minT);

    final points = <Offset>[];
    final stepX = slots.length > 1
        ? size.width / (slots.length - 1)
        : size.width / 2;

    for (int i = 0; i < slots.length; i++) {
      final norm = (slots[i].tempC - minT) / range;
      final x = slots.length > 1 ? i * stepX : size.width / 2;
      final y = topPad + usableHeight * (1 - norm);
      points.add(Offset(x, y));
    }

    // Build smooth cubic bezier path
    final curvePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      curvePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // Subtle area fill under curve
    final fillPath = Path.from(curvePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          FigmaColors.neonPink.withValues(alpha: 0.16),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    // Gradient line stroke
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [
          FigmaColors.cyanAccent,
          FigmaColors.neonPink,
          FigmaColors.amberAccent,
          FigmaColors.greenAccent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(curvePath, strokePaint);

    // Draw nodes & temperature labels
    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final isHighlighted = i == highlightedIndex;
      final dotColor = isHighlighted
          ? FigmaColors.neonPink
          : (i == 0
                ? FigmaColors.cyanAccent
                : (i == points.length - 1
                      ? FigmaColors.greenAccent
                      : FigmaColors.amberAccent));

      if (isHighlighted && enableGlow) {
        final glowPaint = Paint()
          ..color = FigmaColors.neonPink.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
        canvas.drawCircle(pt, 9, glowPaint);
      }

      canvas.drawCircle(
        pt,
        isHighlighted ? 5.0 : 3.2,
        Paint()..color = isHighlighted ? Colors.white : FigmaColors.bgDark,
      );
      canvas.drawCircle(
        pt,
        isHighlighted ? 5.0 : 3.2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = dotColor,
      );

      final labelText =
          '${WeatherFormatter.formatTempValue(slots[i].tempC, unit)}°';
      final tp = TextPainter(
        text: TextSpan(
          text: labelText,
          style: TextStyle(
            color: isHighlighted
                ? FigmaColors.amberAccent
                : FigmaColors.textSecondary,
            fontSize: 10,
            fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(canvas, Offset(pt.dx - tp.width / 2, pt.dy - tp.height - 7));
    }
  }

  @override
  bool shouldRepaint(covariant _TemperatureCurvePainter oldDelegate) {
    return oldDelegate.slots != slots ||
        oldDelegate.highlightedIndex != highlightedIndex ||
        oldDelegate.unit != unit ||
        oldDelegate.enableGlow != enableGlow;
  }
}
