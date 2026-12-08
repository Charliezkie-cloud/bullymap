import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/repositories/custom_location_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late CustomLocationRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = CustomLocationRepository(db.customLocationDao);
  });

  tearDown(() => db.close());

  test('maps stored rows to pinned locations with phone and address', () async {
    await repository.insertCustomLocation(
      name: '  Mango Eatery  ',
      category: '  Restaurants  ',
      latitude: 10.3157,
      longitude: 123.8854,
      email: '  owner@mango.test  ',
      address: '  123 Mango Ave  ',
      phone: '  09171234567  ',
    );

    final locations = await repository.getLocationsByCategory('Restaurants');

    expect(locations, hasLength(1));
    expect(locations.single.name, 'Mango Eatery');
    expect(locations.single.address, '123 Mango Ave');
    expect(locations.single.phone, '09171234567');
    expect(locations.single.latitude, 10.3157);
    expect(locations.single.longitude, 123.8854);
  });

  test(
    'filters by category and returns an empty list when none match',
    () async {
      await repository.insertCustomLocation(
        name: 'Mango Eatery',
        category: 'Restaurants',
        latitude: 10.3157,
        longitude: 123.8854,
        email: 'mango@example.com',
      );
      await repository.insertCustomLocation(
        name: 'Mango Hotel',
        category: 'Hotels',
        latitude: 10.3160,
        longitude: 123.8860,
        email: 'hotel@example.com',
      );

      final restaurants = await repository.getLocationsByCategory(
        'Restaurants',
      );
      final parking = await repository.getLocationsByCategory('Parking');

      expect(restaurants.map((location) => location.name), ['Mango Eatery']);
      expect(parking, isEmpty);
    },
  );

  test(
    'stores blank optional fields as null and falls back for address',
    () async {
      await repository.insertCustomLocation(
        name: 'Mango Eatery',
        category: 'Restaurants',
        latitude: 10.3157,
        longitude: 123.8854,
        email: 'mango@example.com',
        address: '   ',
        phone: '',
      );

      final location = (await repository.getLocationsByCategory('Restaurants'))
          .single;

      expect(location.address, 'Partner Business');
      expect(location.phone, isNull);
    },
  );
}
