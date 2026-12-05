import 'dart:convert';
import 'dart:io';

import 'package:cuaca_bmkg/data/repositories/weather_repository.dart';
import 'package:cuaca_bmkg/domain/entities/location_and_settings.dart';
import 'package:cuaca_bmkg/domain/entities/weather_entities.dart';
import 'package:cuaca_bmkg/presentation/providers/app_providers.dart';
import 'package:cuaca_bmkg/presentation/screens/chart_screen.dart';
import 'package:cuaca_bmkg/presentation/screens/home_screen.dart';
import 'package:cuaca_bmkg/presentation/screens/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockWeatherRepository extends Mock implements WeatherRepository {}

class _FakeWeatherForecastNotifier extends WeatherForecastNotifier {
  final WeatherForecast initialForecast;

  _FakeWeatherForecastNotifier(this.initialForecast);

  @override
  Future<WeatherForecast> build() async => initialForecast;
}

class _FakeActiveLocationNotifier extends ActiveLocationNotifier {
  final RegionLocation initialLocation;

  _FakeActiveLocationNotifier(this.initialLocation);

  @override
  Future<RegionLocation> build() async => initialLocation;
}

class _FakeUserSettingsNotifier extends UserSettingsNotifier {
  @override
  Future<UserSettings> build() async => const UserSettings();
}

class _FakeFavoritesNotifier extends FavoritesNotifier {
  @override
  Future<List<RegionLocation>> build() async => const [];
}

void main() {
  late WeatherForecast offlineMockForecast;
  late RegionLocation defaultLocation;

  setUpAll(() {
    final raw = File('assets/mocks/weather_mock.json').readAsStringSync();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    offlineMockForecast = WeatherForecast.fromBmkgJson(
      decoded,
      fetchedAt: DateTime(2026, 11, 29, 10, 30),
      isFromCache: true,
      isOfflineMode: true,
      isMockFallback: true,
      offlineReason: 'Koneksi timeout',
    );
    defaultLocation = const RegionLocation(
      adm4: '16.71.04.1003',
      village: '24 Ilir',
      district: 'Bukit Kecil',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -2.9896,
      lon: 104.7458,
      isPrimary: true,
    );
  });

  Widget wrapWithProviders(
    Widget child, {
    WeatherRepository? repository,
  }) {
    final mockRepo = repository ?? _MockWeatherRepository();
    return ProviderScope(
      overrides: [
        weatherRepositoryProvider.overrideWithValue(mockRepo),
        activeLocationProvider.overrideWith(
          () => _FakeActiveLocationNotifier(defaultLocation),
        ),
        weatherForecastProvider.overrideWith(
          () => _FakeWeatherForecastNotifier(offlineMockForecast),
        ),
        userSettingsProvider.overrideWith(_FakeUserSettingsNotifier.new),
        favoritesProvider.overrideWith(_FakeFavoritesNotifier.new),
        cacheStatsProvider.overrideWith(
          (ref) async => (cachedCount: 0, approximateBytes: 0),
        ),
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  testWidgets('Beranda menampilkan banner Mode Offline & data cuaca fallback', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithProviders(HomeScreen(onNavigateToGrafik: () {})),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Mode Offline'), findsOneWidget);
    expect(find.text('Kondisi Saat Ini'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsNothing);
  });

  testWidgets('Grafik menampilkan banner Mode Offline & kurva suhu fallback', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithProviders(ChartScreen(onBackToHome: () {})),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Mode Offline'), findsOneWidget);
    expect(find.text('Grafik Cuaca'), findsOneWidget);
    expect(find.text('PROFIL SUHU 24 JAM'), findsOneWidget);
  });

  testWidgets(
    'Setelan tombol Uji Koneksi BMKG menjalankan ping asli dan menampilkan status aktif beserta latensi',
    (tester) async {
      final mockRepo = _MockWeatherRepository();
      when(
        () => mockRepo.testBmkgConnection(adm4: any(named: 'adm4')),
      ).thenAnswer(
        (_) async => (
          isConnected: true,
          latencyMs: 148,
          message: 'Server BMKG aktif • Waktu respons 148 ms',
        ),
      );
      when(() => mockRepo.getCacheStats())
          .thenAnswer((_) async => (cachedCount: 0, approximateBytes: 0));

      await tester.pumpWidget(
        wrapWithProviders(
          SettingsScreen(onSwitchLocationTap: () {}),
          repository: mockRepo,
        ),
      );
      await tester.pumpAndSettle();

      final pingButton = find.text('Uji Koneksi BMKG');
      await tester.ensureVisible(pingButton);
      await tester.tap(pingButton);
      await tester.pumpAndSettle();

      verify(
        () => mockRepo.testBmkgConnection(adm4: '16.71.04.1003'),
      ).called(1);
      expect(find.text('Aktif • 148 ms'), findsOneWidget);
      expect(find.text('Status Server BMKG: Aktif'), findsOneWidget);
      expect(
        find.text('api.bmkg.go.id • Waktu respons: 148 ms'),
        findsOneWidget,
      );
      expect(
        find.text('Server BMKG aktif • Waktu respons 148 ms'),
        findsOneWidget,
      );
    },
  );
}
