import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'domain/entities/location_and_settings.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/screens/chart_screen.dart';
import 'presentation/screens/favorites_screen.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/location_screen.dart';
import 'presentation/screens/settings_screen.dart';
import 'presentation/widgets/app_chrome_widgets.dart';
import 'presentation/widgets/region_search_sheet.dart';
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
      title: 'Langit BMKG Indonesia',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: FigmaColors.bgDark,
        colorScheme: const ColorScheme.dark(
          primary: FigmaColors.neonPink,
          secondary: FigmaColors.cyanAccent,
          surface: FigmaColors.surfaceDark,
        ),
      ),
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: FigmaColors.bgDark,
        colorScheme: const ColorScheme.dark(
          primary: FigmaColors.neonPink,
          secondary: FigmaColors.cyanAccent,
          surface: FigmaColors.surfaceDark,
        ),
      ),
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

  @override
  Widget build(BuildContext context) {
    final activeLoc =
        ref.watch(activeLocationProvider).value ??
        LocationService.bundledRegions.first;
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();

    return Scaffold(
      backgroundColor: FigmaColors.bgDark,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            GlobalTopBar(
              activeLocation: activeLoc,
              onSearchTap: () => _openRegionSearchSheet(context),
              onGridTap: () => setState(() => _currentTabIndex = 2),
              onNotificationTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Peringatan dini cuaca BMKG aktif untuk ${activeLoc.shortCityName} (${activeLoc.adm4}).',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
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
      backgroundColor: FigmaColors.surfaceDark,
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
}
