import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/place_source.dart';
import 'package:bullymap/data/models/enums/user_role.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/models/user_place.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/data/repositories/place_repository.dart';
import 'package:bullymap/data/repositories/user_places_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase db;
  late UserPlacesRepository repository;
  late ProfileRepository profiles;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = UserPlacesRepository(db);
    profiles = ProfileRepository(db.profileDao);
  });

  tearDown(() => db.close());

  Future<String> seedProfile({String email = 'juan@example.com'}) async {
    await profiles.saveProfile(
      Profile(firstName: 'Juan', lastName: 'Dela Cruz', email: email),
    );
    return (await db.profileDao.getCurrentUser())!.id;
  }

  Future<List<UserHistoryRow>> historyRows() {
    return (db.select(
      db.userHistories,
    )..where((history) => history.deletedAt.isNull())).get();
  }

  Future<List<UserFavoriteRow>> favoriteRows() {
    return (db.select(
      db.userFavorites,
    )..where((favorite) => favorite.deletedAt.isNull())).get();
  }

  Future<PlaceRow> createPlace(
    String name, {
    double latitude = 10.3157,
    double longitude = 123.8854,
  }) {
    return db.placeDao.findOrCreateSnapshot(
      name: name,
      latitude: latitude,
      longitude: longitude,
      source: PlaceSource.mapbox,
    );
  }

  test('does not record visits without a local profile', () async {
    await repository.recordVisit(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
    );

    expect(await repository.watchHistory().first, isEmpty);
    expect(await historyRows(), isEmpty);
  });

  test('does not toggle favorites without a local profile', () async {
    final added = await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
    );

    expect(added, isNull);
    expect(await repository.watchFavorites().first, isEmpty);
    expect(await favoriteRows(), isEmpty);
  });

  test('records a visit with trimmed text and null blanks', () async {
    await seedProfile();
    await repository.recordVisit(
      name: '  Mango Eatery ',
      latitude: 10.3157,
      longitude: 123.8854,
      address: '  ',
      phone: ' 09171234567 ',
      email: '',
      logoUrl: '   ',
    );

    final history = await repository.watchHistory().first;

    expect(history, hasLength(1));
    expect(history.single.name, 'Mango Eatery');
    expect(history.single.address, isNull);
    expect(history.single.latitude, 10.3157);

    final place = await db.select(db.places).getSingle();
    expect(place.phone, '09171234567');
    expect(place.email, isNull);
    expect(place.logoUrl, isNull);
    expect(place.source, PlaceSource.mapbox);
    expect((await historyRows()).single.viewCount, 1);
  });

  test('revisiting the same coordinates updates the existing row', () async {
    await seedProfile();
    await repository.recordVisit(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
    );
    await repository.recordVisit(
      name: 'Mango Eatery Updated',
      latitude: 10.3157,
      longitude: 123.8854,
      address: 'New address',
    );

    final history = await repository.watchHistory().first;

    expect(history, hasLength(1));
    expect(history.single.name, 'Mango Eatery Updated');
    expect(history.single.address, 'New address');
    expect(await historyRows(), hasLength(1));
    expect((await historyRows()).single.viewCount, 2);
  });

  test('keeps places at different coordinates as separate visits', () async {
    await seedProfile();
    await repository.recordVisit(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
    );
    await repository.recordVisit(
      name: 'Mango Eatery',
      latitude: 10.3200,
      longitude: 123.8900,
    );

    expect(await repository.watchHistory().first, hasLength(2));
  });

  test('returns history newest first and respects the limit', () async {
    final userId = await seedProfile();
    for (var index = 0; index < 6; index++) {
      final place = await createPlace(
        'Place $index',
        latitude: index.toDouble(),
        longitude: index.toDouble(),
      );
      await db.userHistoryDao.recordView(
        userId,
        place.id,
        timestamp: DateTime.utc(2026, 1, index + 1),
      );
    }

    final history = await repository.watchHistory(limit: 5).first;

    expect(history, hasLength(5));
    expect(history.first.name, 'Place 5');
    expect(history.last.name, 'Place 1');
  });

  test('returns every history row when the limit is null', () async {
    final userId = await seedProfile();
    for (var index = 0; index < 6; index++) {
      final place = await createPlace(
        'Place $index',
        latitude: index.toDouble(),
        longitude: index.toDouble(),
      );
      await db.userHistoryDao.recordView(
        userId,
        place.id,
        timestamp: DateTime.utc(2026, 1, index + 1),
      );
    }

    final history = await repository.watchHistory(limit: null).first;

    expect(history, hasLength(6));
  });

  test('adds and removes a favorite by coordinates', () async {
    await seedProfile();
    const latitude = 10.3157;
    const longitude = 123.8854;

    final added = await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: latitude,
      longitude: longitude,
      address: '123 Mango Avenue',
    );

    expect(added, isTrue);
    expect(
      await repository.isFavorite(latitude: latitude, longitude: longitude),
      isTrue,
    );

    final favorites = await repository.watchFavorites().first;
    expect(favorites, hasLength(1));
    expect(favorites.single.name, 'Mango Eatery');
    expect(favorites.single.address, '123 Mango Avenue');

    final removed = await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: latitude,
      longitude: longitude,
    );

    expect(removed, isFalse);
    expect(
      await repository.isFavorite(latitude: latitude, longitude: longitude),
      isFalse,
    );
    expect(await repository.watchFavorites().first, isEmpty);
    expect(await favoriteRows(), isEmpty);
  });

  test('soft-deletes a favorite and restores it on the next toggle', () async {
    final userId = await seedProfile();
    await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
    );

    final favorite = (await favoriteRows()).single;
    await repository.removeFavorite(favorite.id);

    final tombstone = await db.select(db.userFavorites).getSingle();
    expect(tombstone.deletedAt, isNotNull);
    expect(await favoriteRows(), isEmpty);
    expect(await repository.watchFavorites().first, isEmpty);

    await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
    );

    final restored = await db.select(db.userFavorites).getSingle();
    expect(restored.userId, userId);
    expect(restored.deletedAt, isNull);
    expect(restored.createdAt, favorite.createdAt);
    expect(await favoriteRows(), hasLength(1));
  });

  test('returns favorites newest first and respects the limit', () async {
    final userId = await seedProfile();
    for (var index = 0; index < 6; index++) {
      final place = await createPlace(
        'Place $index',
        latitude: index.toDouble(),
        longitude: index.toDouble(),
      );
      await db.userFavoriteDao.toggle(
        userId,
        place.id,
        timestamp: DateTime.utc(2026, 1, index + 1),
      );
    }

    final favorites = await repository.watchFavorites(limit: 5).first;

    expect(favorites, hasLength(5));
    expect(favorites.first.name, 'Place 5');
    expect(favorites.last.name, 'Place 1');
  });

  test('returns every favorite row when the limit is null', () async {
    final userId = await seedProfile();
    for (var index = 0; index < 6; index++) {
      final place = await createPlace(
        'Place $index',
        latitude: index.toDouble(),
        longitude: index.toDouble(),
      );
      await db.userFavoriteDao.toggle(
        userId,
        place.id,
        timestamp: DateTime.utc(2026, 1, index + 1),
      );
    }

    final favorites = await repository.watchFavorites(limit: null).first;

    expect(favorites, hasLength(6));
  });

  test('maps history and favorite timestamps to UserPlace', () async {
    final userId = await seedProfile();
    final historyPlace = await createPlace(
      'History place',
      latitude: 1,
      longitude: 1,
    );
    final favoritePlace = await createPlace(
      'Favorite place',
      latitude: 2,
      longitude: 2,
    );
    await db.userHistoryDao.recordView(
      userId,
      historyPlace.id,
      timestamp: DateTime.utc(2026, 3, 4),
    );
    await db.userFavoriteDao.toggle(
      userId,
      favoritePlace.id,
      timestamp: DateTime.utc(2026, 5, 6),
    );

    final history = await repository.watchHistory().first;
    final favorites = await repository.watchFavorites().first;

    expect(history.single.timestamp, DateTime.utc(2026, 3, 4).toLocal());
    expect(favorites.single.timestamp, DateTime.utc(2026, 5, 6).toLocal());
  });

  test('UserPlace carries the place fields', () async {
    await seedProfile();
    await repository.recordVisit(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
      address: '123 Mango Avenue',
    );

    final UserPlace place = (await repository.watchHistory().first).single;

    expect(place.name, 'Mango Eatery');
    expect(place.address, '123 Mango Avenue');
    expect(place.latitude, 10.3157);
    expect(place.longitude, 123.8854);
    expect(place.isCustomLocation, isFalse);
  });

  test('does not transfer local place ownership between profiles', () async {
    final firstUserId = await seedProfile();
    await PlaceRepository(db).insertLocalPlace(
      name: 'Mango Eatery',
      category: 'Restaurants',
      latitude: 10.3157,
      longitude: 123.8854,
      email: 'mango@example.com',
    );
    final originalPlace = await db.select(db.places).getSingle();

    final secondUserId = const Uuid().v7();
    final secondUpdatedAt = DateTime.utc(2100);
    await db.profileDao.insertProfile(
      user: UsersCompanion.insert(
        id: Value(secondUserId),
        email: 'maria@example.com',
        role: UserRole.member,
        createdAt: Value(secondUpdatedAt),
        updatedAt: Value(secondUpdatedAt),
      ),
      profile: ProfilesCompanion.insert(
        userId: secondUserId,
        firstName: 'Maria',
        lastName: 'Santos',
        createdAt: Value(secondUpdatedAt),
        updatedAt: Value(secondUpdatedAt),
      ),
    );

    await repository.toggleFavorite(
      name: originalPlace.name,
      latitude: originalPlace.latitude,
      longitude: originalPlace.longitude,
      isCustomLocation: true,
    );

    final place = await db.select(db.places).getSingle();
    final favorite = (await favoriteRows()).single;
    expect(place.id, originalPlace.id);
    expect(place.ownerUserId, firstUserId);
    expect(favorite.userId, secondUserId);
    expect(favorite.placeId, originalPlace.id);
  });

  test('keeps favorites and history separate per local profile', () async {
    final firstUserId = await seedProfile();
    await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
    );
    await repository.recordVisit(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
    );

    final secondUserId = const Uuid().v7();
    final secondUpdatedAt = DateTime.utc(2100);
    await db.profileDao.insertProfile(
      user: UsersCompanion.insert(
        id: Value(secondUserId),
        email: 'maria@example.com',
        role: UserRole.member,
        createdAt: Value(secondUpdatedAt),
        updatedAt: Value(secondUpdatedAt),
      ),
      profile: ProfilesCompanion.insert(
        userId: secondUserId,
        firstName: 'Maria',
        lastName: 'Santos',
        createdAt: Value(secondUpdatedAt),
        updatedAt: Value(secondUpdatedAt),
      ),
    );

    expect(secondUserId, isNot(firstUserId));
    expect((await db.profileDao.getCurrentUser())!.id, secondUserId);
    expect(await repository.watchFavorites().first, isEmpty);
    expect(await repository.watchHistory().first, isEmpty);

    await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
    );

    expect(await favoriteRows(), hasLength(2));
    expect(await historyRows(), hasLength(1));
  });

  test(
    'stores a Mapbox favorite as a snapshot without a local place',
    () async {
      await seedProfile();

      final added = await repository.toggleFavorite(
        name: 'Mango Eatery',
        address: '123 Mango Avenue',
        latitude: 10.3157,
        longitude: 123.8854,
        mapboxId: 'poi.mango',
      );

      expect(added, isTrue);
      expect(await db.select(db.places).get(), isEmpty);

      final favorite = (await favoriteRows()).single;
      expect(favorite.id, isNotEmpty);
      expect(favorite.placeId, isNull);
      expect(favorite.mapboxId, 'poi.mango');
      expect(favorite.name, 'Mango Eatery');
      expect(favorite.address, '123 Mango Avenue');
      expect(favorite.latitude, 10.3157);
      expect(favorite.longitude, 123.8854);
      expect(
        await repository.isFavorite(
          latitude: 10.3157,
          longitude: 123.8854,
          mapboxId: 'poi.mango',
        ),
        isTrue,
      );

      final favorites = await repository.watchFavorites().first;
      expect(favorites, hasLength(1));
      expect(favorites.single.id, favorite.id);
      expect(favorites.single.mapboxId, 'poi.mango');
      expect(favorites.single.placeId, isNull);
      expect(favorites.single.phone, isNull);
      expect(favorites.single.email, isNull);
      expect(favorites.single.logoUrl, isNull);
      expect(favorites.single.isCustomLocation, isFalse);

      await repository.removeFavorite(favorites.single.id);
      expect(await favoriteRows(), isEmpty);
      expect(
        await repository.isFavorite(
          latitude: 10.3157,
          longitude: 123.8854,
          mapboxId: 'poi.mango',
        ),
        isFalse,
      );
    },
  );

  test('records and updates Mapbox history snapshots by feature id', () async {
    await seedProfile();

    await repository.recordVisit(
      name: 'Mango Eatery',
      address: '123 Mango Avenue',
      latitude: 10.3157,
      longitude: 123.8854,
      mapboxId: 'poi.mango',
    );
    await repository.recordVisit(
      name: 'Mango Eatery Updated',
      address: '456 Mango Avenue',
      latitude: 10.3157,
      longitude: 123.8854,
      mapboxId: 'poi.mango',
    );

    expect(await db.select(db.places).get(), isEmpty);
    final history = (await historyRows()).single;
    expect(history.id, isNotEmpty);
    expect(history.placeId, isNull);
    expect(history.mapboxId, 'poi.mango');
    expect(history.name, 'Mango Eatery Updated');
    expect(history.address, '456 Mango Avenue');
    expect(history.viewCount, 2);

    final places = await repository.watchHistory().first;
    expect(places, hasLength(1));
    expect(places.single.id, history.id);
    expect(places.single.mapboxId, 'poi.mango');
    expect(places.single.name, 'Mango Eatery Updated');
  });

  test('keeps Mapbox target ids case-sensitive', () async {
    await seedProfile();

    await repository.toggleFavorite(
      name: 'Upper Mango',
      latitude: 1,
      longitude: 1,
      mapboxId: 'poi.Mango',
    );
    await repository.toggleFavorite(
      name: 'Lower Mango',
      latitude: 2,
      longitude: 2,
      mapboxId: 'poi.mango',
    );

    expect(await favoriteRows(), hasLength(2));
    expect(
      (await repository.isFavorite(
        latitude: 1,
        longitude: 1,
        mapboxId: 'poi.Mango',
      )),
      isTrue,
    );
    expect(
      (await repository.isFavorite(
        latitude: 2,
        longitude: 2,
        mapboxId: 'poi.MANGO',
      )),
      isFalse,
    );
  });

  test('reuses a legacy place target before creating a Mapbox row', () async {
    await seedProfile();
    await repository.toggleFavorite(
      name: 'Legacy Mango',
      latitude: 10.3157,
      longitude: 123.8854,
    );
    final legacy = (await favoriteRows()).single;
    expect(legacy.placeId, isNotNull);

    final removed = await repository.toggleFavorite(
      name: 'Legacy Mango',
      latitude: 10.3157,
      longitude: 123.8854,
      mapboxId: 'poi.legacy-mango',
    );

    expect(removed, isFalse);
    expect(await favoriteRows(), isEmpty);
    expect(await db.select(db.places).get(), hasLength(1));

    final added = await repository.toggleFavorite(
      name: 'Legacy Mango',
      latitude: 10.3157,
      longitude: 123.8854,
      mapboxId: 'poi.legacy-mango',
    );

    expect(added, isTrue);
    final active = await favoriteRows();
    expect(active, hasLength(1));
    expect(active.single.placeId, isNull);
    expect(active.single.mapboxId, 'poi.legacy-mango');
  });

  test('rejects an invalid snapshot before writing it', () async {
    await seedProfile();

    await expectLater(
      repository.toggleFavorite(
        name: '   ',
        latitude: 10.3157,
        longitude: 123.8854,
        mapboxId: 'poi.invalid',
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.recordVisit(
        name: 'Invalid place',
        latitude: 91,
        longitude: 123.8854,
        mapboxId: 'poi.invalid',
      ),
      throwsArgumentError,
    );

    expect(await favoriteRows(), isEmpty);
    expect(await historyRows(), isEmpty);
  });

  test('hides a favorite whose place was soft-deleted', () async {
    await seedProfile();
    await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
    );
    final place = await db.select(db.places).getSingle();

    await (db.update(db.places)..where((row) => row.id.equals(place.id))).write(
      PlacesCompanion(deletedAt: Value(DateTime.utc(2026, 12, 29))),
    );

    expect(await repository.watchFavorites().first, isEmpty);
    expect(await favoriteRows(), hasLength(1));
  });
}
