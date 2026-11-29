import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/app_database.dart';
import '../../data/local/local_prefs_service.dart';
import '../../data/remote/bmkg_api_client.dart';
import '../../data/repositories/weather_repository.dart';
import '../../domain/entities/location_and_settings.dart';
import '../../domain/entities/weather_entities.dart';
import '../../services/location/location_service.dart';

// --- CORE SERVICE & REPOSITORY PROVIDERS ---

final localPrefsProvider = Provider<LocalPrefsService>((ref) {
  return LocalPrefsService();
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});

final bmkgApiClientProvider = Provider<BmkgApiClient>((ref) {
  return BmkgApiClient();
});

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  return WeatherRepository(
    apiClient: ref.watch(bmkgApiClientProvider),
    db: ref.watch(appDatabaseProvider),
    prefs: ref.watch(localPrefsProvider),
  );
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

// --- ACTIVE LOCATION PROVIDER ---

class ActiveLocationNotifier extends AsyncNotifier<RegionLocation> {
  @override
  Future<RegionLocation> build() async {
    final prefs = ref.read(localPrefsProvider);
    return prefs.getActiveLocation();
  }

  Future<void> setLocation(RegionLocation location) async {
    final prefs = ref.read(localPrefsProvider);
    await prefs.saveActiveLocation(location);
    state = AsyncData(location);
  }

  Future<void> detectViaGps() async {
    final locationService = ref.read(locationServiceProvider);
    final resolved = await locationService.resolveCurrentLocation();
    await setLocation(resolved);
  }
}

final activeLocationProvider =
    AsyncNotifierProvider<ActiveLocationNotifier, RegionLocation>(
      ActiveLocationNotifier.new,
    );

// --- WEATHER FORECAST PROVIDER ---

class WeatherForecastNotifier extends AsyncNotifier<WeatherForecast> {
  @override
  Future<WeatherForecast> build() async {
    final location = await ref.watch(activeLocationProvider.future);
    final repo = ref.read(weatherRepositoryProvider);
    return repo.getForecast(location);
  }

  Future<bool> refreshManual() async {
    final location = await ref.read(activeLocationProvider.future);
    final repo = ref.read(weatherRepositoryProvider);
    if (repo.isManualRefreshOnCooldown(location.adm4)) {
      return false; // Masih dalam jeda 60 detik
    }

    // Pertahankan data yang sudah tampil di layar selama refresh agar UI tidak berkedip kosong
    final hadData = state.hasValue;
    if (!hadData) {
      state = const AsyncLoading();
    }

    final nextState = await AsyncValue.guard(
      () => repo.getForecast(location, forceRefresh: true),
    );
    if (ref.mounted) {
      state = nextState;
    }
    return true;
  }
}

final weatherForecastProvider =
    AsyncNotifierProvider<WeatherForecastNotifier, WeatherForecast>(
      WeatherForecastNotifier.new,
    );

// --- FAVORITES PROVIDER ---

class FavoritesNotifier extends AsyncNotifier<List<RegionLocation>> {
  @override
  Future<List<RegionLocation>> build() async {
    final repo = ref.read(weatherRepositoryProvider);
    return repo.getFavorites();
  }

  Future<bool> addFavorite(RegionLocation location) async {
    final repo = ref.read(weatherRepositoryProvider);
    final success = await repo.addFavorite(location);
    if (success) {
      state = AsyncData(await repo.getFavorites());
    }
    return success;
  }

  Future<void> removeFavorite(String adm4) async {
    final repo = ref.read(weatherRepositoryProvider);
    await repo.removeFavorite(adm4);
    state = AsyncData(await repo.getFavorites());
  }

  Future<void> setPrimary(String adm4) async {
    final repo = ref.read(weatherRepositoryProvider);
    await repo.setPrimaryFavorite(adm4);
    final updated = await repo.getFavorites();
    state = AsyncData(updated);
    final primary = updated.where((e) => e.adm4 == adm4).firstOrNull;
    if (primary != null) {
      await ref.read(activeLocationProvider.notifier).setLocation(primary);
    }
  }

  Future<void> refreshSingleFavorite(RegionLocation location) async {
    final repo = ref.read(weatherRepositoryProvider);
    await repo.getForecast(location, forceRefresh: true);
    state = AsyncData(await repo.getFavorites());
  }
}

final favoritesProvider =
    AsyncNotifierProvider<FavoritesNotifier, List<RegionLocation>>(
      FavoritesNotifier.new,
    );

// --- USER SETTINGS PROVIDER ---

class UserSettingsNotifier extends AsyncNotifier<UserSettings> {
  @override
  Future<UserSettings> build() async {
    final prefs = ref.read(localPrefsProvider);
    return prefs.getUserSettings();
  }

  Future<bool> updateSettings(UserSettings newSettings) async {
    final previous = state.value;
    state = AsyncData(newSettings);
    final prefs = ref.read(localPrefsProvider);
    final ok = await prefs.saveUserSettings(newSettings);
    if (!ok && previous != null) {
      state = AsyncData(previous);
    }
    return ok;
  }
}

final userSettingsProvider =
    AsyncNotifierProvider<UserSettingsNotifier, UserSettings>(
      UserSettingsNotifier.new,
    );

// --- CACHE STATS PROVIDER (Untuk Halaman Pengaturan) ---

final cacheStatsProvider =
    FutureProvider<({int cachedCount, int approximateBytes})>((ref) async {
      // Dengarkan perubahan cuaca agar statistik ter-update otomatis
      ref.watch(weatherForecastProvider);
      final repo = ref.read(weatherRepositoryProvider);
      return repo.getCacheStats();
    });

// --- BMKG CONNECTION TEST STATE (Untuk Halaman Setelan) ---

class BmkgConnectionTestState {
  final bool isTesting;
  final BmkgPingResult? lastResult;
  final DateTime? testedAt;

  const BmkgConnectionTestState({
    this.isTesting = false,
    this.lastResult,
    this.testedAt,
  });
}

class BmkgConnectionTestNotifier extends Notifier<BmkgConnectionTestState> {
  @override
  BmkgConnectionTestState build() => const BmkgConnectionTestState();

  Future<BmkgPingResult> runPingTest() async {
    state = BmkgConnectionTestState(
      isTesting: true,
      lastResult: state.lastResult,
      testedAt: state.testedAt,
    );

    try {
      final activeAdm4 =
          ref.read(activeLocationProvider).value?.adm4 ?? '16.71.04.1003';
      final result = await ref
          .read(weatherRepositoryProvider)
          .testBmkgConnection(adm4: activeAdm4);
      if (ref.mounted) {
        state = BmkgConnectionTestState(
          isTesting: false,
          lastResult: result,
          testedAt: DateTime.now(),
        );
      }
      return result;
    } catch (_) {
      const fallback = (
        isConnected: false,
        latencyMs: 0,
        message: 'Gagal menjalankan uji koneksi ke server BMKG.',
      );
      if (ref.mounted) {
        state = BmkgConnectionTestState(
          isTesting: false,
          lastResult: fallback,
          testedAt: DateTime.now(),
        );
      }
      return fallback;
    }
  }
}

final bmkgConnectionTestProvider =
    NotifierProvider<BmkgConnectionTestNotifier, BmkgConnectionTestState>(
      BmkgConnectionTestNotifier.new,
    );
