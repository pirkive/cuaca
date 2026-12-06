import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'domain/entities/location_and_settings.dart';
import 'domain/entities/weather_entities.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/screens/chart_screen.dart';
import 'presentation/screens/favorites_screen.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/location_screen.dart';
import 'presentation/screens/settings_screen.dart';
import 'presentation/widgets/app_chrome_widgets.dart';
import 'presentation/widgets/region_search_sheet.dart';
import 'presentation/widgets/top_bar_sheets.dart';
import 'services/location/location_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: CuacaBmkgApp()));
}

class CuacaBmkgApp extends ConsumerWidget {
  const CuacaBmkgApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();

    final themeMode = switch (settings.themePreference) {
      AppThemePreference.dark => ThemeMode.dark,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.auto => ThemeMode.system,
    };

    return MaterialApp(
      title: 'Cuaca',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.buildLightTheme(),
      darkTheme: AppTheme.buildDarkTheme(),
      home: const MainShellScreen(),
    );
  }
}

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _currentTabIndex = 0;
  String? _lastReadAlertAdm4;

  @override
  Widget build(BuildContext context) {
    final activeLoc =
        ref.watch(activeLocationProvider).value ??
        LocationService.bundledRegions.first;
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();
    final forecast = ref.watch(weatherForecastProvider).value;

    final hasUnreadAlert = _lastReadAlertAdm4 != activeLoc.adm4;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            GlobalTopBar(
              activeLocation: activeLoc,
              hasUnreadAlert: hasUnreadAlert,
              onSearchTap: () => _openRegionSearchSheet(context),
              onGridTap: () => _openQuickSummarySheet(
                context,
                activeLoc: activeLoc,
                forecast: forecast,
                settings: settings,
              ),
              onNotificationTap: () {
                setState(() => _lastReadAlertAdm4 = activeLoc.adm4);
                _openWeatherAlertSheet(
                  context,
                  activeLoc: activeLoc,
                  forecast: forecast,
                  settings: settings,
                );
              },
            ),
            Expanded(
              child: IndexedStack(
                index: _currentTabIndex,
                children: [
                  HomeScreen(
                    onNavigateToGrafik: () =>
                        setState(() => _currentTabIndex = 1),
                  ),
                  ChartScreen(
                    onBackToHome: () => setState(() => _currentTabIndex = 0),
                  ),
                  LocationScreen(
                    onOpenDashboard: () => setState(() => _currentTabIndex = 0),
                  ),
                  FavoritesScreen(
                    onOpenDashboard: () => setState(() => _currentTabIndex = 0),
                    onOpenMap: () => setState(() => _currentTabIndex = 2),
                  ),
                  SettingsScreen(
                    onSwitchLocationTap: () => _openRegionSearchSheet(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: FloatingBottomNavBar(
        currentIndex: _currentTabIndex,
        enableGlow: settings.atmosphericGlowEnabled,
        onTap: (idx) => setState(() => _currentTabIndex = idx),
      ),
    );
  }

  void _openRegionSearchSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (ctx) => RegionSearchSheet(
        title: 'Cari Wilayah ADM4 BMKG',
        subtitle: 'Database Kemendagri lengkap seluruh Indonesia',
        onSelected: (item) async {
          await ref.read(activeLocationProvider.notifier).setLocation(item);
          if (ctx.mounted) Navigator.of(ctx).pop();
        },
      ),
    );
  }

  void _openWeatherAlertSheet(
    BuildContext context, {
    required RegionLocation activeLoc,
    required WeatherForecast? forecast,
    required UserSettings settings,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (ctx) => WeatherAlertSheet(
        activeLocation: activeLoc,
        forecast: forecast,
        settings: settings,
        onRefreshTap: () => ref.invalidate(weatherForecastProvider),
      ),
    );
  }

  void _openQuickSummarySheet(
    BuildContext context, {
    required RegionLocation activeLoc,
    required WeatherForecast? forecast,
    required UserSettings settings,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (ctx) => QuickSummarySheet(
        activeLocation: activeLoc,
        forecast: forecast,
        settings: settings,
        onSearchTap: () => _openRegionSearchSheet(context),
        onRefreshTap: () => ref.invalidate(weatherForecastProvider),
        onNavigateTab: (idx) => setState(() => _currentTabIndex = idx),
      ),
    );
  }
}
