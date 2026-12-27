import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/place_source.dart';
import 'package:bullymap/data/models/enums/user_role.dart';
import 'package:bullymap/data/repositories/place_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase db;
  late PlaceRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = PlaceRepository(db);
  });

  tearDown(() => db.close());

  test('maps stored rows to pinned locations with phone and address', () async {
    await repository.insertLocalPlace(
      name: '  Mango Eatery  ',
      category: '  Restaurants  ',
      latitude: 10.3157,
      longitude: 123.8854,
      email: '  owner@mango.test  ',
      address: '  123 Mango Ave  ',
      phone: '  09171234567  ',
    );

    final locations = await repository.getLocalPlacesByCategory('Restaurants');

    expect(locations, hasLength(1));
    expect(locations.single.name, 'Mango Eatery');
    expect(locations.single.address, '123 Mango Ave');
    expect(locations.single.phone, '09171234567');
    expect(locations.single.latitude, 10.3157);
    expect(locations.single.longitude, 123.8854);
  });

  test('stores local places with the backend category code', () async {
    await repository.insertLocalPlace(
      name: 'Mango Eatery',
      category: '  Restaurants  ',
      latitude: 10.3157,
      longitude: 123.8854,
      email: 'mango@example.com',
    );

    final row = await db.select(db.places).getSingle();
    expect(row.categoryCode, 'RESTAURANTS');
    expect(row.source, PlaceSource.localCustom);
    expect(row.publicId, isNull);
  });

  test(
    'filters by category and returns an empty list when none match',
    () async {
      await repository.insertLocalPlace(
        name: 'Mango Eatery',
        category: 'Restaurants',
        latitude: 10.3157,
        longitude: 123.8854,
        email: 'mango@example.com',
      );
      await repository.insertLocalPlace(
        name: 'Mango Hotel',
        category: 'Hotels',
        latitude: 10.3160,
        longitude: 123.8860,
        email: 'hotel@example.com',
      );

      final restaurants = await repository.getLocalPlacesByCategory(
        'Restaurants',
      );
      final parking = await repository.getLocalPlacesByCategory('Parking');

      expect(restaurants.map((location) => location.name), ['Mango Eatery']);
      expect(parking, isEmpty);
    },
  );

  test(
    'stores blank optional fields as null and falls back for address',
    () async {
      await repository.insertLocalPlace(
        name: 'Mango Eatery',
        category: 'Restaurants',
        latitude: 10.3157,
        longitude: 123.8854,
        email: 'mango@example.com',
        address: '   ',
        phone: '',
      );

      final location = (await repository.getLocalPlacesByCategory(
        'Restaurants',
      )).single;

      expect(location.address, 'Partner Business');
      expect(location.phone, isNull);
    },
  );

  test('assigns a new local place to the current local user', () async {
    final userId = const Uuid().v7();
    final now = DateTime.now().toUtc();
    await db.profileDao.insertProfile(
      user: UsersCompanion.insert(
        id: Value(userId),
        email: 'juan@example.com',
        role: UserRole.member,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      profile: ProfilesCompanion.insert(
        userId: userId,
        firstName: 'Juan',
        lastName: 'Dela Cruz',
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );

    await repository.insertLocalPlace(
      name: 'Mango Eatery',
      category: 'Restaurants',
      latitude: 10.3157,
      longitude: 123.8854,
      email: 'mango@example.com',
    );

    final place = await db.select(db.places).getSingle();
    expect(place.ownerUserId, userId);
  });
}
