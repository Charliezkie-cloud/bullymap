import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/saved_place.dart';
import 'package:bullymap/data/repositories/saved_place_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late SavedPlaceRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = SavedPlaceRepository(
      db.profileDao,
      db.historyDao,
      db.favoriteDao,
    );
  });

  tearDown(() => db.close());

  Future<void> seedProfile() {
    return db.profileDao.insert(
      ProfilesCompanion.insert(
        firstName: 'Juan',
        lastName: 'Dela Cruz',
        email: 'juan@example.com',
      ),
    );
  }

  Future<List<HistoryRow>> historyRows() => db.select(db.history).get();

  Future<List<FavoriteRow>> favoriteRows() => db.select(db.favorites).get();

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

    final row = (await historyRows()).single;
    expect(row.phone, '09171234567');
    expect(row.email, isNull);
    expect(row.logoUrl, isNull);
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
    await seedProfile();
    for (var index = 0; index < 6; index++) {
      await db.historyDao.recordVisit(
        HistoryCompanion.insert(
          name: 'Place $index',
          latitude: index.toDouble(),
          longitude: index.toDouble(),
          lastVisitedAt: Value(DateTime(2026, 1, index + 1)),
          updatedAt: Value(DateTime(2026, 1, index + 1)),
        ),
      );
    }

    final history = await repository.watchHistory(limit: 5).first;

    expect(history, hasLength(5));
    expect(history.first.name, 'Place 5');
    expect(history.last.name, 'Place 1');
  });

  test('returns every history row when the limit is null', () async {
    await seedProfile();
    for (var index = 0; index < 6; index++) {
      await db.historyDao.recordVisit(
        HistoryCompanion.insert(
          name: 'Place $index',
          latitude: index.toDouble(),
          longitude: index.toDouble(),
          lastVisitedAt: Value(DateTime(2026, 1, index + 1)),
          updatedAt: Value(DateTime(2026, 1, index + 1)),
        ),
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

  test('returns favorites newest first and respects the limit', () async {
    await seedProfile();
    for (var index = 0; index < 6; index++) {
      await db.favoriteDao.insert(
        FavoritesCompanion.insert(
          name: 'Place $index',
          latitude: index.toDouble(),
          longitude: index.toDouble(),
          createdAt: Value(DateTime(2026, 1, index + 1)),
          updatedAt: Value(DateTime(2026, 1, index + 1)),
        ),
      );
    }

    final favorites = await repository.watchFavorites(limit: 5).first;

    expect(favorites, hasLength(5));
    expect(favorites.first.name, 'Place 5');
    expect(favorites.last.name, 'Place 1');
  });

  test('returns every favorite row when the limit is null', () async {
    await seedProfile();
    for (var index = 0; index < 6; index++) {
      await db.favoriteDao.insert(
        FavoritesCompanion.insert(
          name: 'Place $index',
          latitude: index.toDouble(),
          longitude: index.toDouble(),
          createdAt: Value(DateTime(2026, 1, index + 1)),
          updatedAt: Value(DateTime(2026, 1, index + 1)),
        ),
      );
    }

    final favorites = await repository.watchFavorites(limit: null).first;

    expect(favorites, hasLength(6));
  });

  test('maps history and favorite timestamps to SavedPlace', () async {
    await seedProfile();
    await db.historyDao.recordVisit(
      HistoryCompanion.insert(
        name: 'History place',
        latitude: 1,
        longitude: 1,
        lastVisitedAt: Value(DateTime(2026, 3, 4)),
        updatedAt: Value(DateTime(2026, 3, 4)),
      ),
    );
    await db.favoriteDao.insert(
      FavoritesCompanion.insert(
        name: 'Favorite place',
        latitude: 2,
        longitude: 2,
        createdAt: Value(DateTime(2026, 5, 6)),
        updatedAt: Value(DateTime(2026, 5, 6)),
      ),
    );

    final history = await repository.watchHistory().first;
    final favorites = await repository.watchFavorites().first;

    expect(history.single.timestamp, DateTime(2026, 3, 4));
    expect(favorites.single.timestamp, DateTime(2026, 5, 6));
  });

  test('SavedPlace carries the place fields', () async {
    await seedProfile();
    await repository.recordVisit(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
      address: '123 Mango Avenue',
    );

    final SavedPlace place = (await repository.watchHistory().first).single;

    expect(place.name, 'Mango Eatery');
    expect(place.address, '123 Mango Avenue');
    expect(place.latitude, 10.3157);
    expect(place.longitude, 123.8854);
  });
}
