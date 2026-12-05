import 'package:material_ui/material_ui.dart';

import '../../core/utils/weather_formatter.dart';
import '../../domain/entities/location_and_settings.dart';
import '../../domain/entities/weather_entities.dart';
import 'app_chrome_widgets.dart';

/// Modal Bottom Sheet Detail Cuaca 3-Jam sesuai Screen 05 Figma
Future<void> showWeatherSlotDetailModal({
  required BuildContext context,
  required WeatherSlot slot,
  required String timezoneLabel,
  required UserSettings settings,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _WeatherSlotDetailSheet(
      slot: slot,
      timezoneLabel: timezoneLabel,
      settings: settings,
    ),
  );
}

class _WeatherSlotDetailSheet extends StatelessWidget {
  final WeatherSlot slot;
  final String timezoneLabel;
  final UserSettings settings;

  const _WeatherSlotDetailSheet({
    required this.slot,
    required this.timezoneLabel,
    required this.settings,
  });

  String _windDirectionIndo(String wd) {
    const map = {
      'N': 'Utara',
      'NE': 'Timur Laut',
      'E': 'Timur',
      'SE': 'Tenggara',
      'S': 'Selatan',
      'SW': 'Barat Daya',
      'W': 'Barat',
      'NW': 'Barat Laut',
    };
    return map[wd.toUpperCase()] ?? wd;
  }

  @override
  Widget build(BuildContext context) {
    final rainText = slot.rainMm != null
        ? '${slot.rainMm!.toStringAsFixed(slot.rainMm! % 1 == 0 ? 0 : 1)} mm'
        : '0 mm';

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: FigmaColors.surfaceDark,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: FigmaColors.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: FigmaColors.textMuted.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: FigmaColors.neonPink,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'DETAIL CUACA',
                style: TextStyle(
                  color: FigmaColors.neonPink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: FigmaColors.surfaceElevated,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: FigmaColors.textSecondary,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                WeatherFormatter.formatHourWithZone(
                  slot.timeLocal,
                  timezoneLabel,
                ),
                style: const TextStyle(
                  color: FigmaColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                slot.weatherDesc,
                style: const TextStyle(
                  color: FigmaColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _DetailMetricCard(
                  label: 'Suhu Udara',
                  value: WeatherFormatter.formatTempWithUnit(
                    slot.tempC,
                    settings.temperatureUnit,
                  ),
                  valueColor: FigmaColors.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DetailMetricCard(
                  label: 'Kelembapan',
                  value: '${slot.humidity}%',
                  valueColor: FigmaColors.cyanAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DetailMetricCard(
                  label: 'Tutupan Awan',
                  value: '${slot.cloudCoverPct}%',
                  valueColor: FigmaColors.neonPink,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DetailMetricCard(
                  label: 'Jarak Pandang',
                  value: slot.visibilityText,
                  valueColor: FigmaColors.amberAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DetailMetricCard(
                  label: 'Kecepatan Angin',
                  value: WeatherFormatter.formatWindSpeed(
                    slot.windSpeedKmh,
                    settings.windSpeedUnit,
                  ),
                  subValue: '(${_windDirectionIndo(slot.windFrom)})',
                  valueColor: FigmaColors.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DetailMetricCard(
                  label: 'Potensi Curah Hujan',
                  value: rainText,
                  valueColor: FigmaColors.greenAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: FigmaColors.surfaceElevated,
                foregroundColor: FigmaColors.textPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: const Text(
                'Tutup',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subValue;
  final Color valueColor;

  const _DetailMetricCard({
    required this.label,
    required this.value,
    this.subValue,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: FigmaColors.bgDark.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: FigmaColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: FigmaColors.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: valueColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (subValue != null) ...[
                const SizedBox(width: 4),
                Text(
                  subValue!,
                  style: const TextStyle(
                    color: FigmaColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
