/// Pemetaan kode cuaca resmi BMKG ke deskripsi & kategori visual.
enum WeatherCategory { clearDay, cloudy, rain, thunderstorm, hazeFog, night }

class WeatherCodeMapper {
  WeatherCodeMapper._();

  static const Map<int, String> descriptions = {
    0: 'Cerah',
    1: 'Cerah Berawan',
    2: 'Cerah Berawan',
    3: 'Berawan',
    4: 'Berawan Tebal',
    5: 'Udara Kabur',
    10: 'Asap',
    45: 'Kabut',
    60: 'Hujan Ringan',
    61: 'Hujan Sedang',
    63: 'Hujan Lebat',
    80: 'Hujan Lokal',
    95: 'Hujan Petir',
    97: 'Hujan Petir',
  };

  static String getDescription(int code, {String? fallback}) {
    return descriptions[code] ?? fallback ?? 'Tidak Diketahui';
  }

  /// Jam lokal 06.00 sampai 17.59 dianggap siang, selain itu malam.
  static bool isDaytime(DateTime localTime) {
    final hour = localTime.hour;
    return hour >= 6 && hour <= 17;
  }

  static WeatherCategory getCategory(int code, DateTime localTime) {
    // Petir kapan pun tetap memakai kategori petir
    if (code == 95 || code == 97) {
      return WeatherCategory.thunderstorm;
    }
    if (!isDaytime(localTime)) {
      return WeatherCategory.night;
    }
    if (code == 0 || code == 1 || code == 2) {
      return WeatherCategory.clearDay;
    }
    if (code == 3 || code == 4) {
      return WeatherCategory.cloudy;
    }
    if (code == 5 || code == 10 || code == 45) {
      return WeatherCategory.hazeFog;
    }
    if (code == 60 || code == 61 || code == 63 || code == 80) {
      return WeatherCategory.rain;
    }
    return WeatherCategory.clearDay;
  }

  static const Map<String, String> windDirectionsId = {
    'N': 'utara',
    'NNE': 'utara timur laut',
    'NE': 'timur laut',
    'ENE': 'timur timur laut',
    'E': 'timur',
    'ESE': 'timur tenggara',
    'SE': 'tenggara',
    'SSE': 'selatan tenggara',
    'S': 'selatan',
    'SSW': 'selatan barat daya',
    'SW': 'barat daya',
    'WSW': 'barat barat daya',
    'W': 'barat',
    'WNW': 'barat barat laut',
    'NW': 'barat laut',
    'NNW': 'utara barat laut',
    'VARIABLE': 'berubah-ubah',
  };

  static String formatWindDirection(String? code) {
    if (code == null || code.trim().isEmpty) return '-';
    final normalized = code.trim().toUpperCase();
    final mapped = windDirectionsId[normalized];
    if (mapped != null) {
      return 'Dari $mapped';
    }
    return code;
  }
}

class AppConstants {
  AppConstants._();

  static const String bmkgAttribution =
      'Sumber data: BMKG (Badan Meteorologi, Klimatologi, dan Geofisika)';
  static const String bmkgPortalUrl = 'https://data.bmkg.go.id/';

  static const Duration splashMinDuration = Duration(milliseconds: 800);
  static const Duration searchDebounce = Duration(milliseconds: 300);
  static const Duration weatherCacheTtl = Duration(hours: 3);
  static const Duration weatherManualRefreshCooldown = Duration(seconds: 60);
  static const Duration earthquakeCacheTtl = Duration(minutes: 5);
  static const Duration earthquakeManualRefreshCooldown = Duration(minutes: 2);
  static const Duration dioConnectTimeout = Duration(seconds: 8);
  static const Duration dioSendTimeout = Duration(seconds: 8);
  static const Duration dioReceiveTimeout = Duration(seconds: 15);
  static const Duration bmkgFetchOverallTimeout = Duration(seconds: 18);
  static const Duration bmkgPingConnectTimeout = Duration(seconds: 6);
  static const Duration bmkgPingReceiveTimeout = Duration(seconds: 12);
  static const Duration gpsTimeout = Duration(seconds: 10);

  static const double locationReuseDistanceMeters = 1000.0; // 1 km
  static const double maxValidDistanceMeters = 10000.0; // 10 km
  static const double fallbackBoundingBoxDeg = 0.1;
  static const double minNameSimilarityScore = 0.7;

  static const int maxFavorites = 10;
  static const int maxRecentSearches = 5;
  static const int maxSearchResults = 20;
  static const int maxWeatherCacheEntries = 30;
}
