import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/constants/weather_codes.dart';
import '../../core/error/app_error.dart';
import '../../domain/entities/location_and_settings.dart';

class LocationService {
  /// Dataset kelurahan Palembang & kota besar Indonesia (pengganti sementara wilayah.sqlite)
  static const List<RegionLocation> bundledRegions = [
    RegionLocation(
      adm4: '16.71.04.1003',
      village: '24 Ilir',
      district: 'Bukit Kecil',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -2.9896,
      lon: 104.7458,
      cachedTempC: 29,
      cachedWeatherCode: 1,
      cachedHumidity: 78,
      cachedWindSpeedKmh: 18,
      cachedCloudCoverPct: 65,
    ),
    RegionLocation(
      adm4: '16.71.04.1002',
      village: 'Talang Semut',
      district: 'Bukit Kecil',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -2.9935,
      lon: 104.7412,
      cachedTempC: 28,
      cachedWeatherCode: 60,
      cachedHumidity: 85,
      cachedWindSpeedKmh: 20,
      cachedCloudCoverPct: 95,
    ),
    RegionLocation(
      adm4: '16.71.04.1004',
      village: '19 Ilir',
      district: 'Bukit Kecil',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -2.9865,
      lon: 104.7520,
      cachedTempC: 29,
      cachedWeatherCode: 1,
      cachedHumidity: 76,
      cachedWindSpeedKmh: 16,
      cachedCloudCoverPct: 55,
    ),
    RegionLocation(
      adm4: '16.71.04.1001',
      village: '22 Ilir',
      district: 'Bukit Kecil',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -2.9918,
      lon: 104.7535,
      cachedTempC: 30,
      cachedWeatherCode: 0,
      cachedHumidity: 74,
      cachedWindSpeedKmh: 17,
      cachedCloudCoverPct: 30,
    ),
    RegionLocation(
      adm4: '16.71.07.1004',
      village: 'Demang Lebar Daun',
      district: 'Ilir Barat I',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -2.9762,
      lon: 104.7294,
      cachedTempC: 30,
      cachedWeatherCode: 4,
      cachedHumidity: 72,
      cachedWindSpeedKmh: 14,
      cachedCloudCoverPct: 80,
    ),
    RegionLocation(
      adm4: '16.71.07.1001',
      village: 'Bukit Lama',
      district: 'Ilir Barat I',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -2.9985,
      lon: 104.7245,
      cachedTempC: 29,
      cachedWeatherCode: 3,
      cachedHumidity: 79,
      cachedWindSpeedKmh: 15,
      cachedCloudCoverPct: 70,
    ),
    RegionLocation(
      adm4: '16.71.07.1005',
      village: 'Siring Agung',
      district: 'Ilir Barat I',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -2.9688,
      lon: 104.7210,
      cachedTempC: 31,
      cachedWeatherCode: 1,
      cachedHumidity: 70,
      cachedWindSpeedKmh: 16,
      cachedCloudCoverPct: 40,
    ),
    RegionLocation(
      adm4: '16.71.05.1003',
      village: '16 Ilir',
      district: 'Ilir Timur I',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -2.9881,
      lon: 104.7601,
      cachedTempC: 29,
      cachedWeatherCode: 1,
      cachedHumidity: 75,
      cachedWindSpeedKmh: 15,
      cachedCloudCoverPct: 45,
    ),
    RegionLocation(
      adm4: '16.71.14.1001',
      village: 'Plaju Ulu',
      district: 'Plaju',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -3.0012,
      lon: 104.7820,
      cachedTempC: 28,
      cachedWeatherCode: 60,
      cachedHumidity: 84,
      cachedWindSpeedKmh: 19,
      cachedCloudCoverPct: 88,
    ),
    RegionLocation(
      adm4: '16.71.17.1001',
      village: '15 Ulu',
      district: 'Jakabaring',
      city: 'Kota Palembang',
      province: 'Sumatera Selatan',
      lat: -3.0185,
      lon: 104.7745,
      cachedTempC: 30,
      cachedWeatherCode: 1,
      cachedHumidity: 73,
      cachedWindSpeedKmh: 18,
      cachedCloudCoverPct: 50,
    ),
    RegionLocation(
      adm4: '16.10.04.2015',
      village: 'Tanjung Pering',
      district: 'Indralaya Utara',
      city: 'Kabupaten Ogan Ilir',
      province: 'Sumatera Selatan',
      lat: -3.2185,
      lon: 104.6480,
      cachedTempC: 31,
      cachedWeatherCode: 1,
      cachedHumidity: 71,
      cachedWindSpeedKmh: 14,
      cachedCloudCoverPct: 45,
    ),
    RegionLocation(
      adm4: '31.71.03.1001',
      village: 'Kemayoran',
      district: 'Kemayoran',
      city: 'Kota Adm. Jakarta Pusat',
      province: 'DKI Jakarta',
      lat: -6.1611,
      lon: 106.8512,
      cachedTempC: 32,
      cachedWeatherCode: 1,
      cachedHumidity: 68,
      cachedWindSpeedKmh: 15,
      cachedCloudCoverPct: 40,
    ),
  ];

  /// Daftar unik kecamatan untuk chip filter di halaman Lokasi
  List<String> get availableDistricts {
    final set = <String>{};
    for (final r in bundledRegions) {
      set.add(r.district);
    }
    return set.toList();
  }

  /// Pencarian lokal offline (maks 20 hasil)
  List<RegionLocation> searchRegions({
    String query = '',
    String? districtFilter,
  }) {
    final q = _normalize(query);
    Iterable<RegionLocation> results = bundledRegions;

    if (districtFilter != null && districtFilter.isNotEmpty) {
      results = results.where(
        (r) => r.district.toLowerCase() == districtFilter.toLowerCase(),
      );
    }

    if (q.isEmpty) {
      return results.take(AppConstants.maxSearchResults).toList();
    }

    final scored = <({RegionLocation loc, int score})>[];
    for (final item in results) {
      final v = _normalize(item.village);
      final d = _normalize(item.district);
      final c = _normalize(item.city);
      final p = _normalize(item.province);
      final code = item.adm4.toLowerCase();

      int score = 0;
      if (v == q || code == q) {
        score = 100;
      } else if (v.startsWith(q)) {
        score = 85;
      } else if (v.contains(q)) {
        score = 70;
      } else if (d.contains(q)) {
        score = 55;
      } else if (c.contains(q)) {
        score = 45;
      } else if (p.contains(q) || code.contains(q)) {
        score = 30;
      }

      if (score > 0) {
        scored.add((loc: item, score: score));
      }
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored
        .take(AppConstants.maxSearchResults)
        .map((e) => e.loc)
        .toList();
  }

  /// Mengambil koordinat GPS & mencocokkan ke kelurahan adm4 terdekat
  Future<RegionLocation> resolveCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const AppError(
        type: AppErrorType.locationServiceDisabled,
        message: 'GPS belum aktif. Nyalakan lokasi di pengaturan perangkat.',
      );
    }

    var status = await Permission.locationWhenInUse.status;
    if (status.isDenied) {
      status = await Permission.locationWhenInUse.request();
    }

    if (status.isPermanentlyDenied) {
      throw const AppError(
        type: AppErrorType.locationPermissionPermanentlyDenied,
        message: 'Izin lokasi dimatikan. Aktifkan lewat pengaturan HP.',
      );
    }

    if (!status.isGranted) {
      throw const AppError(
        type: AppErrorType.locationPermissionDenied,
        message: 'Tanpa lokasi, kami tidak bisa menampilkan cuaca di sekitarmu. Kamu tetap bisa memilih lokasi manual.',
      );
    }

    late final Position pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: AppConstants.gpsTimeout,
        ),
      );
    } catch (e) {
      throw AppError(
        type: AppErrorType.timeout,
        message: 'Sinyal GPS lemah. Coba lagi atau pilih lokasi manual.',
        cause: e,
      );
    }

    return matchNearestRegion(pos.latitude, pos.longitude);
  }

  /// Mencocokkan koordinat ke kelurahan terdekat via rumus Haversine
  RegionLocation matchNearestRegion(double lat, double lon) {
    RegionLocation nearest = bundledRegions.first;
    double minDistance = double.infinity;

    for (final region in bundledRegions) {
      final dist = haversineMeters(lat, lon, region.lat, region.lon);
      if (dist < minDistance) {
        minDistance = dist;
        nearest = region;
      }
    }

    final isApprox = minDistance > AppConstants.maxValidDistanceMeters;
    return nearest.copyWith(
      confidence: isApprox ? LocationConfidence.low : LocationConfidence.high,
    );
  }

  double haversineMeters(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371000.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  double _degToRad(double deg) => deg * (math.pi / 180.0);

  String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(
          RegExp(
            r'^(kelurahan|kel\.|desa|kecamatan|kec\.|kota adm\.|kota|kabupaten|kab\.)\s+',
          ),
          '',
        )
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .trim();
  }
}
