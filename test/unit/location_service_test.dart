import 'package:cuaca_bmkg/data/local/wilayah_database.dart';
import 'package:cuaca_bmkg/domain/entities/location_and_settings.dart';
import 'package:cuaca_bmkg/services/location/location_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';
import 'package:mocktail/mocktail.dart';

class _MockWilayahDatabase extends Mock implements WilayahDatabase {}

void main() {
  late _MockWilayahDatabase mockDb;

  setUp(() {
    mockDb = _MockWilayahDatabase();
  });

  test(
    'resolveCoordinatesToRegion memilih adm4 paling akurat saat nama kelurahan sama di beberapa kota',
    () async {
      when(
        () => mockDb.findCandidatesByAdminNames(
          village: any(named: 'village'),
          district: any(named: 'district'),
          city: any(named: 'city'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer(
        (_) async => const [
          RegionLocation(
            adm4: '13.71.01.1001',
            village: 'Pasar Baru',
            district: 'Padang Selatan',
            city: 'Kota Padang',
            province: 'Sumatera Barat',
            lat: 0,
            lon: 0,
          ),
          RegionLocation(
            adm4: '31.71.02.1001',
            village: 'Pasar Baru',
            district: 'Sawah Besar',
            city: 'Kota Administrasi Jakarta Pusat',
            province: 'Daerah Khusus Ibukota Jakarta',
            lat: 0,
            lon: 0,
          ),
        ],
      );

      final service = LocationService(
        wilayahDatabase: mockDb,
        placemarkLookup: (lat, lon) async => const [
          Placemark(
            subLocality: 'Kel. Pasar Baru',
            locality: 'Kecamatan Sawah Besar',
            subAdministrativeArea: 'Kota Jakarta Pusat',
            administrativeArea: 'DKI Jakarta',
          ),
        ],
      );

      final result = await service.resolveCoordinatesToRegion(-6.165, 106.835);

      expect(result.adm4, '31.71.02.1001');
      expect(result.village, 'Pasar Baru');
      expect(result.district, 'Sawah Besar');
      expect(result.lat, -6.165);
      expect(result.lon, 106.835);
      expect(result.confidence, LocationConfidence.high);
    },
  );

  test(
    'resolveCoordinatesToRegion memakai fallback Haversine saat geocoder gagal/offline',
    () async {
      final service = LocationService(
        wilayahDatabase: mockDb,
        placemarkLookup: (lat, lon) async =>
            throw Exception('Geocoder offline'),
      );

      // Koordinat dekat 24 Ilir Palembang
      final result = await service.resolveCoordinatesToRegion(-2.9895, 104.7459);

      expect(result.adm4, '16.71.04.1003');
      expect(result.village, '24 Ilir');
      expect(result.confidence, LocationConfidence.high);
    },
  );

  test(
    'selectBestPlacemarkMatch menandai confidence low jika hanya kecamatan dan kota yang cocok',
    () {
      final service = LocationService(wilayahDatabase: mockDb);
      final matched = service.selectBestPlacemarkMatch(
        const [
          RegionLocation(
            adm4: '32.73.02.1001',
            village: 'Cipaganti',
            district: 'Coblong',
            city: 'Kota Bandung',
            province: 'Jawa Barat',
            lat: 0,
            lon: 0,
          ),
        ],
        village: '',
        district: 'Kec. Coblong',
        city: 'Kota Bandung',
        province: 'West Java',
        gpsLat: -6.89,
        gpsLon: 107.61,
      );

      expect(matched, isNotNull);
      expect(matched!.adm4, '32.73.02.1001');
      expect(matched.confidence, LocationConfidence.low);
      expect(matched.lat, -6.89);
      expect(matched.lon, 107.61);
    },
  );
}
