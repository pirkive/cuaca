import 'package:material_ui/material_ui.dart';

import '../../core/utils/weather_formatter.dart';
import '../../domain/entities/location_and_settings.dart';
import '../../domain/entities/weather_entities.dart';

/// Warna token utama sesuai desain Figma (mendukung Dark & Light Mode)
class FigmaColors {
  FigmaColors._();

  // --- Dark Mode Tokens ---
  static const Color bgDark = Color(0xFF0E0D15);
  static const Color surfaceDark = Color(0xFF191724);
  static const Color surfaceElevated = Color(0xFF221F30);
  static const Color borderSubtle = Color(0xFF2D2940);

  // --- Light Mode Tokens ---
  static const Color bgLight = Color(0xFFF6F5FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceElevatedLight = Color(0xFFEDEAF5);
  static const Color borderSubtleLight = Color(0xFFE2DFEC);

  // --- Accents ---
  static const Color neonPink = Color(0xFFFF4D8D);
  static const Color neonPurple = Color(0xFFD926A9);
  static const Color neonCoral = Color(0xFFFF6B6B);
  static const Color cyanAccent = Color(0xFF38BDF8);
  static const Color cyanAccentLight = Color(0xFF0284C7);
  static const Color amberAccent = Color(0xFFFBBF24);
  static const Color amberAccentLight = Color(0xFFD97706);
  static const Color greenAccent = Color(0xFF34D399);

  // --- Text Tokens ---
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const Color textPrimaryLight = Color(0xFF181424);
  static const Color textSecondaryLight = Color(0xFF475569);
  static const Color textMutedLight = Color(0xFF64748B);

  // --- Theme-Aware Helpers ---
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bg(BuildContext context) => isDark(context) ? bgDark : bgLight;

  static Color surface(BuildContext context) =>
      isDark(context) ? surfaceDark : surfaceLight;

  static Color surfaceElev(BuildContext context) =>
      isDark(context) ? surfaceElevated : surfaceElevatedLight;

  static Color border(BuildContext context) =>
      isDark(context) ? borderSubtle : borderSubtleLight;

  static Color textPrim(BuildContext context) =>
      isDark(context) ? textPrimary : textPrimaryLight;

  static Color textSec(BuildContext context) =>
      isDark(context) ? textSecondary : textSecondaryLight;

  static Color textMut(BuildContext context) =>
      isDark(context) ? textMuted : textMutedLight;

  static Color cyan(BuildContext context) =>
      isDark(context) ? cyanAccent : cyanAccentLight;

  static Color amber(BuildContext context) =>
      isDark(context) ? amberAccent : amberAccentLight;

  static const LinearGradient primaryPillGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFD926A9), Color(0xFFFF5C8D)],
  );

  static const LinearGradient heroCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD926A9), Color(0xFFE84393), Color(0xFFFF6B81)],
  );
}

/// Global Top Bar sesuai Figma: Grid button | Search Pill + ADM4 | Bell button
class GlobalTopBar extends StatelessWidget {
  final RegionLocation activeLocation;
  final VoidCallback onSearchTap;
  final VoidCallback? onGridTap;
  final VoidCallback? onNotificationTap;
  final bool hasUnreadAlert;

  const GlobalTopBar({
    super.key,
    required this.activeLocation,
    required this.onSearchTap,
    this.onGridTap,
    this.onNotificationTap,
    this.hasUnreadAlert = true,
  });

  @override
  Widget build(BuildContext context) {
    final headerText =
        '${activeLocation.shortCityName} (${activeLocation.village})';
    final cyanColor = FigmaColors.cyan(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          _CircleIconButton(
            icon: Icons.grid_view_rounded,
            onTap: onGridTap ?? onSearchTap,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: onSearchTap,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: FigmaColors.surface(context),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: FigmaColors.border(context)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: cyanColor,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        headerText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: FigmaColors.textPrim(context),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: cyanColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: cyanColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        'ADM4',
                        style: TextStyle(
                          color: cyanColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          _CircleIconButton(
            icon: Icons.notifications_none_rounded,
            showBadge: hasUnreadAlert,
            onTap: onNotificationTap ?? () {},
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool showBadge;

  const _CircleIconButton({
    required this.icon,
    required this.onTap,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: FigmaColors.surface(context),
          shape: BoxShape.circle,
          border: Border.all(color: FigmaColors.border(context)),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: FigmaColors.textPrim(context), size: 20),
            if (showBadge)
              Positioned(
                top: 11,
                right: 12,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: FigmaColors.neonPink,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Floating 5-Tab Pill Bottom Navigation Bar sesuai varian Figma
class FloatingBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool enableGlow;

  const FloatingBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.enableGlow = true,
  });

  static const List<({IconData icon, String label})> _items = [
    (icon: Icons.wb_sunny_outlined, label: 'BERANDA'),
    (icon: Icons.show_chart_rounded, label: 'GRAFIK'),
    (icon: Icons.near_me_outlined, label: 'LOKASI'),
    (icon: Icons.bookmark_border_rounded, label: 'FAVORIT'),
    (icon: Icons.tune_rounded, label: 'SETELAN'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = FigmaColors.isDark(context);

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: FigmaColors.surface(context).withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: FigmaColors.border(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(_items.length, (index) {
            final item = _items[index];
            final isSelected = index == currentIndex;

            return Expanded(
              child: GestureDetector(
                onTap: () => onTap(index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? FigmaColors.primaryPillGradient
                        : null,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: isSelected && enableGlow
                        ? [
                            BoxShadow(
                              color: FigmaColors.neonPink.withValues(
                                alpha: 0.42,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        size: 19,
                        color: isSelected
                            ? Colors.white
                            : FigmaColors.textSec(context),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          letterSpacing: 0.3,
                          color: isSelected
                              ? Colors.white
                              : FigmaColors.textSec(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Banner indikator Mode Offline yang dipakai bersama di tab Beranda dan Grafik.
class OfflineModeBanner extends StatelessWidget {
  final WeatherForecast forecast;
  final VoidCallback? onRetry;
  final bool isRetrying;

  const OfflineModeBanner({
    super.key,
    required this.forecast,
    this.onRetry,
    this.isRetrying = false,
  });

  @override
  Widget build(BuildContext context) {
    final amberColor = FigmaColors.amber(context);
    final description = forecast.isMockFallback
        ? 'Mode Offline • Menampilkan data cadangan lokal (cache kosong)'
        : 'Mode Offline • Menampilkan data tersimpan (${WeatherFormatter.formatHourWithZone(forecast.fetchedAt, forecast.location.timezoneLabel)})';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: FigmaColors.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: amberColor.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.offline_bolt_rounded,
            color: amberColor,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              description,
              style: TextStyle(
                color: FigmaColors.textSec(context),
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: isRetrying ? null : onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: amberColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: isRetrying
                    ? SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: amberColor,
                        ),
                      )
                    : Icon(
                        Icons.refresh_rounded,
                        color: amberColor,
                        size: 14,
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}