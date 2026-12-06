import 'package:material_ui/material_ui.dart';

import '../constants/weather_codes.dart';

class AppColors {
  AppColors._();

  // Base Dark Surfaces (dari Figma)
  static const Color background = Color(0xFF100D1B);
  static const Color surfaceDark = Color(0xFF141120);
  static const Color cardSurface = Color(0xFF1D1928);
  static const Color cardSurfaceElevated = Color(0xFF252137);
  static const Color borderSubtle = Color(0x1AFFFFFF); // White 10%
  static const Color borderHighlight = Color(0x4DF044A5); // Pink 30%

  // Base Light Surfaces (Mode Terang)
  static const Color backgroundLight = Color(0xFFF6F5FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardSurfaceLight = Color(0xFFFFFFFF);
  static const Color cardSurfaceElevatedLight = Color(0xFFEDEAF5);
  static const Color borderSubtleLight = Color(0x1A100D1B); // Dark 10%

  // Brand & Hero Gradients (lin ungu pink dari Figma)
  static const Color gradientPurple = Color(0xFFC72ACB);
  static const Color gradientPink = Color(0xFFEF398F);
  static const Color gradientCoral = Color(0xFFFF765E);
  static const Color primaryMagenta = Color(0xFFF044A5);

  // Text Colors - Dark Mode
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFE7DFF4);
  static const Color textMuted = Color(0xFFDABFD1);
  static const Color textCaption = Color(0xFFA28A9A);

  // Text Colors - Light Mode
  static const Color textPrimaryLight = Color(0xFF181424);
  static const Color textSecondaryLight = Color(0xFF433D56);
  static const Color textMutedLight = Color(0xFF6B647D);
  static const Color textCaptionLight = Color(0xFF837C96);

  // Metric Icon Accents (dari Figma)
  static const Color accentCyan = Color(0xFF69D6E8);
  static const Color accentCyanLight = Color(0xFF9BF0FF);
  static const Color accentCyanDark = Color(0xFF0097B2);
  static const Color accentYellow = Color(0xFFFFD45A);
  static const Color accentOrange = Color(0xFFFF9B4A);
  static const Color accentCoral = Color(0xFFFF586F);

  // Functional & Magnitude Badges
  static const Color success = Color(0xFF2EBD85);
  static const Color warning = Color(0xFFF5A623);
  static const Color danger = Color(0xFFE5484D);

  static Color magnitudeBadgeColor(double magnitude) {
    if (magnitude < 5.0) return success;
    if (magnitude < 6.0) return warning;
    if (magnitude < 7.0) return accentOrange;
    return danger;
  }
}

@immutable
class AppWeatherTheme extends ThemeExtension<AppWeatherTheme> {
  final LinearGradient heroGradient;
  final Color onHeroText;
  final Color cardColor;
  final Color cardBorderColor;
  final Color accentColor;

  const AppWeatherTheme({
    required this.heroGradient,
    required this.onHeroText,
    required this.cardColor,
    required this.cardBorderColor,
    required this.accentColor,
  });

  factory AppWeatherTheme.fromCategory(
    WeatherCategory category, {
    bool isLight = false,
  }) {
    final cardBg = isLight ? AppColors.cardSurfaceLight : AppColors.cardSurface;
    final cardBorder = isLight
        ? AppColors.borderSubtleLight
        : AppColors.borderSubtle;

    switch (category) {
      case WeatherCategory.clearDay:
        return AppWeatherTheme(
          heroGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.gradientPurple,
              AppColors.gradientPink,
              AppColors.gradientCoral,
            ],
            stops: [0.0, 0.5, 1.0],
          ),
          onHeroText: AppColors.textPrimary,
          cardColor: cardBg,
          cardBorderColor: cardBorder,
          accentColor: AppColors.primaryMagenta,
        );
      case WeatherCategory.cloudy:
        return AppWeatherTheme(
          heroGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4A4E69), Color(0xFF22223B)],
          ),
          onHeroText: AppColors.textPrimary,
          cardColor: cardBg,
          cardBorderColor: cardBorder,
          accentColor: isLight
              ? AppColors.accentCyanDark
              : AppColors.accentCyan,
        );
      case WeatherCategory.rain:
        return AppWeatherTheme(
          heroGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2B5876), Color(0xFF1A2942)],
          ),
          onHeroText: AppColors.textPrimary,
          cardColor: cardBg,
          cardBorderColor: cardBorder,
          accentColor: isLight
              ? AppColors.accentCyanDark
              : AppColors.accentCyan,
        );
      case WeatherCategory.thunderstorm:
        return AppWeatherTheme(
          heroGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4A148C), Color(0xFF1A1A2E)],
          ),
          onHeroText: AppColors.textPrimary,
          cardColor: cardBg,
          cardBorderColor: AppColors.borderHighlight,
          accentColor: AppColors.accentYellow,
        );
      case WeatherCategory.hazeFog:
        return AppWeatherTheme(
          heroGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF5C6B73), Color(0xFF253237)],
          ),
          onHeroText: AppColors.textPrimary,
          cardColor: cardBg,
          cardBorderColor: cardBorder,
          accentColor: isLight
              ? AppColors.textSecondaryLight
              : AppColors.textSecondary,
        );
      case WeatherCategory.night:
        return AppWeatherTheme(
          heroGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF241B4B), Color(0xFF141128)],
          ),
          onHeroText: AppColors.textSecondary,
          cardColor: cardBg,
          cardBorderColor: cardBorder,
          accentColor: AppColors.primaryMagenta,
        );
    }
  }

  @override
  AppWeatherTheme copyWith({
    LinearGradient? heroGradient,
    Color? onHeroText,
    Color? cardColor,
    Color? cardBorderColor,
    Color? accentColor,
  }) {
    return AppWeatherTheme(
      heroGradient: heroGradient ?? this.heroGradient,
      onHeroText: onHeroText ?? this.onHeroText,
      cardColor: cardColor ?? this.cardColor,
      cardBorderColor: cardBorderColor ?? this.cardBorderColor,
      accentColor: accentColor ?? this.accentColor,
    );
  }

  @override
  AppWeatherTheme lerp(ThemeExtension<AppWeatherTheme>? other, double t) {
    if (other is! AppWeatherTheme) return this;
    return AppWeatherTheme(
      heroGradient:
          LinearGradient.lerp(heroGradient, other.heroGradient, t) ??
          heroGradient,
      onHeroText: Color.lerp(onHeroText, other.onHeroText, t) ?? onHeroText,
      cardColor: Color.lerp(cardColor, other.cardColor, t) ?? cardColor,
      cardBorderColor:
          Color.lerp(cardBorderColor, other.cardBorderColor, t) ??
          cardBorderColor,
      accentColor: Color.lerp(accentColor, other.accentColor, t) ?? accentColor,
    );
  }
}

class AppTheme {
  AppTheme._();

  static const double cardRadius = 20.0;
  static const double screenPadding = 16.0;
  static const double minTouchTarget = 48.0;
  static const Duration defaultAnimDuration = Duration(milliseconds: 220);

  static ThemeData buildDarkTheme({
    WeatherCategory weatherCategory = WeatherCategory.clearDay,
  }) {
    final weatherExt = AppWeatherTheme.fromCategory(
      weatherCategory,
      isLight: false,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryMagenta,
        onPrimary: AppColors.textPrimary,
        secondary: AppColors.accentCyan,
        onSecondary: AppColors.background,
        surface: AppColors.cardSurface,
        onSurface: AppColors.textPrimary,
        error: AppColors.danger,
        onError: AppColors.textPrimary,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 72,
          fontWeight: FontWeight.w700,
          height: 1.0,
          color: AppColors.textPrimary,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.textSecondary,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: AppColors.textCaption,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      extensions: [weatherExt],
    );
  }

  static ThemeData buildLightTheme({
    WeatherCategory weatherCategory = WeatherCategory.clearDay,
  }) {
    final weatherExt = AppWeatherTheme.fromCategory(
      weatherCategory,
      isLight: true,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: AppColors.backgroundLight,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primaryMagenta,
        onPrimary: AppColors.textPrimary,
        secondary: AppColors.accentCyanDark,
        onSecondary: AppColors.surfaceLight,
        surface: AppColors.cardSurfaceLight,
        onSurface: AppColors.textPrimaryLight,
        error: AppColors.danger,
        onError: AppColors.textPrimary,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 72,
          fontWeight: FontWeight.w700,
          height: 1.0,
          color: AppColors.textPrimaryLight,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimaryLight,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimaryLight,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.textSecondaryLight,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: AppColors.textCaptionLight,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurfaceLight,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: AppColors.borderSubtleLight, width: 1),
        ),
      ),
      extensions: [weatherExt],
    );
  }
}
