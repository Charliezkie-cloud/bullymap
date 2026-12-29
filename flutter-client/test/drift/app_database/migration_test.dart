// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;
import 'generated/schema_v6.dart' as v6;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // The following template shows how to write tests ensuring your migrations
  // preserve existing data.
  // Testing this can be useful for migrations that change existing columns
  // (e.g. by alterating their type or constraints). Migrations that only add
  // tables or columns typically don't need these advanced tests. For more
  // information, see https://drift.simonbinder.eu/migrations/tests/#verifying-data-integrity
  // TODO: This generated template shows how these tests could be written. Adopt
  // it to your own needs when testing migrations with data integrity.
  test('migration from v1 to v2 does not corrupt data', () async {
    // Add data to insert into the old database, and the expected rows after the
    // migration.
    // TODO: Fill these lists
    final oldCustomLocationsData = <v1.CustomLocationsData>[];
    final expectedNewCustomLocationsData = <v2.CustomLocationsData>[];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.customLocations, oldCustomLocationsData);
      },
      validateItems: (newDb) async {
        expect(
          expectedNewCustomLocationsData,
          await newDb.select(newDb.customLocations).get(),
        );
      },
    );
  });

  test('migration from v2 to v3 keeps locations and backfills email', () async {
    final oldCustomLocationsData = <v2.CustomLocationsData>[
      const v2.CustomLocationsData(
        id: 1,
        name: 'Mango Eatery',
        category: 'Restaurants',
        latitude: 10.3157,
        longitude: 123.8854,
        phone: '09171234567',
        isInvestor: 1,
      ),
    ];
    final expectedNewCustomLocationsData = <v3.CustomLocationsData>[
      const v3.CustomLocationsData(
        id: 1,
        name: 'Mango Eatery',
        category: 'Restaurants',
        latitude: 10.3157,
        longitude: 123.8854,
        phone: '09171234567',
        email: 'unknown@example.com',
      ),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 3,
      createOld: v2.DatabaseAtV2.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.customLocations, oldCustomLocationsData);
      },
      validateItems: (newDb) async {
        expect(
          expectedNewCustomLocationsData,
          await newDb.select(newDb.customLocations).get(),
        );
      },
    );
  });

  test(
    'migration from v4 to v5 keeps custom locations without a profile',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 4,
        newVersion: 5,
        createOld: v4.DatabaseAtV4.new,
        createNew: v5.DatabaseAtV5.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch.insertAll(oldDb.customLocations, [
            const v4.CustomLocationsData(
              id: 1,
              name: 'Mango Eatery',
              category: 'Restaurants',
              latitude: 10.3157,
              longitude: 123.8854,
              email: 'mango@example.com',
            ),
          ]);
        },
        validateItems: (newDb) async {
          final users = await newDb.select(newDb.users).get();
          final profiles = await newDb.select(newDb.profiles).get();
          final places = await newDb.select(newDb.places).get();
          final favorites = await newDb.select(newDb.userFavorites).get();
          final histories = await newDb.select(newDb.userHistories).get();

          expect(users, isEmpty);
          expect(profiles, isEmpty);
          expect(places, hasLength(1));
          expect(places.single.ownerUserId, isNull);
          expect(places.single.source, 'localCustom');
          expect(favorites, isEmpty);
          expect(histories, isEmpty);
        },
      );
    },
  );

  test(
    'migration from v4 to v5 uses the most recent profile for saved data',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 4,
        newVersion: 5,
        createOld: v4.DatabaseAtV4.new,
        createNew: v5.DatabaseAtV5.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch.insertAll(oldDb.profiles, [
            const v4.ProfilesData(
              id: 'user-old',
              firstName: 'Old',
              lastName: 'Profile',
              email: 'old@example.com',
              createdAt: '2026-01-01T00:00:00.000Z',
              updatedAt: '2026-01-01T00:00:00.000Z',
            ),
            const v4.ProfilesData(
              id: 'user-current',
              firstName: 'Current',
              lastName: 'Profile',
              email: 'current@example.com',
              createdAt: '2026-02-01T00:00:00.000Z',
              updatedAt: '2026-02-01T00:00:00.000Z',
            ),
          ]);
          batch.insertAll(oldDb.favorites, [
            const v4.FavoritesData(
              id: 'favorite-1',
              name: 'Mango Eatery',
              latitude: 10.3157,
              longitude: 123.8854,
              isCustomLocation: 0,
              createdAt: '2026-02-02T00:00:00.000Z',
              updatedAt: '2026-02-02T00:00:00.000Z',
            ),
          ]);
        },
        validateItems: (newDb) async {
          final users = await newDb.select(newDb.users).get();
          final profiles = await newDb.select(newDb.profiles).get();
          final favorites = await newDb.select(newDb.userFavorites).get();

          expect(users, hasLength(2));
          expect(profiles, hasLength(2));
          expect(favorites, hasLength(1));
          expect(favorites.single.userId, 'user-current');
        },
      );
    },
  );

  test('migration from v4 to v6 preserves the normalized saved data', () async {
    const profileCreatedAt = '2026-01-01T00:00:00.000Z';
    const profileUpdatedAt = '2026-01-02T00:00:00.000Z';
    const customLocationName = 'Mango Eatery';
    const customLocationLatitude = 10.3157;
    const customLocationLongitude = 123.8854;

    await verifier.testWithDataIntegrity(
      oldVersion: 4,
      newVersion: 6,
      createOld: v4.DatabaseAtV4.new,
      createNew: v6.DatabaseAtV6.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.profiles, [
          const v4.ProfilesData(
            id: 'user-1',
            firstName: 'Juan',
            lastName: 'Dela Cruz',
            email: 'juan@example.com',
            phone: '09171234567',
            location: 'Cebu City',
            birthDate: '1990-01-05',
            createdAt: profileCreatedAt,
            updatedAt: profileUpdatedAt,
          ),
        ]);
        batch.insertAll(oldDb.customLocations, [
          const v4.CustomLocationsData(
            id: 1,
            name: customLocationName,
            category: 'Restaurants',
            latitude: customLocationLatitude,
            longitude: customLocationLongitude,
            email: 'mango@example.com',
          ),
          const v4.CustomLocationsData(
            id: 2,
            name: 'Cafe Uno',
            category: 'Cafe & Bar',
            latitude: 3,
            longitude: 3,
            email: 'cafe@example.com',
          ),
        ]);
        batch.insertAll(oldDb.favorites, [
          const v4.FavoritesData(
            id: 'favorite-1',
            name: 'Mango Favorite',
            address: '123 Mango Avenue',
            latitude: customLocationLatitude,
            longitude: customLocationLongitude,
            isCustomLocation: 1,
            createdAt: '2026-01-03T00:00:00.000Z',
            updatedAt: '2026-01-04T00:00:00.000Z',
          ),
          const v4.FavoritesData(
            id: 'favorite-2',
            name: 'Mapbox Favorite',
            latitude: 2,
            longitude: 2,
            isCustomLocation: 0,
            createdAt: '2026-01-05T00:00:00.000Z',
            updatedAt: '2026-01-06T00:00:00.000Z',
          ),
        ]);
        batch.insertAll(oldDb.history, [
          const v4.HistoryData(
            id: 'history-1',
            name: 'Mango History',
            latitude: customLocationLatitude,
            longitude: customLocationLongitude,
            isCustomLocation: 1,
            lastVisitedAt: '2026-01-08T00:00:00.000Z',
            createdAt: '2026-01-07T00:00:00.000Z',
            updatedAt: '2026-01-08T00:00:00.000Z',
          ),
          const v4.HistoryData(
            id: 'history-2',
            name: 'Mapbox History',
            latitude: 2,
            longitude: 2,
            isCustomLocation: 0,
            lastVisitedAt: '2026-01-10T00:00:00.000Z',
            createdAt: '2026-01-09T00:00:00.000Z',
            updatedAt: '2026-01-10T00:00:00.000Z',
          ),
        ]);
      },
      validateItems: (newDb) async {
        final users = await newDb.select(newDb.users).get();
        final profiles = await newDb.select(newDb.profiles).get();
        final categories = await newDb.select(newDb.categories).get();
        final places = await newDb.select(newDb.places).get();
        final favorites = await newDb.select(newDb.userFavorites).get();
        final histories = await newDb.select(newDb.userHistories).get();

        expect(users, hasLength(1));
        expect(users.single.id, 'user-1');
        expect(users.single.publicId, isNull);
        expect(users.single.email, 'juan@example.com');
        expect(users.single.role, 'member');

        expect(profiles, hasLength(1));
        expect(profiles.single.userId, 'user-1');
        expect(profiles.single.firstName, 'Juan');
        expect(profiles.single.createdAt, profileCreatedAt);
        expect(profiles.single.updatedAt, profileUpdatedAt);

        expect(categories, hasLength(11));
        expect(
          categories.any(
            (category) =>
                category.code == 'LOCAL_CAFE_BAR' &&
                category.name == 'Cafe & Bar',
          ),
          isTrue,
        );

        expect(places, hasLength(3));
        final customPlace = places.singleWhere(
          (place) => place.name == customLocationName,
        );
        expect(customPlace.ownerUserId, 'user-1');
        expect(customPlace.categoryCode, 'RESTAURANTS');
        expect(customPlace.source, 'localCustom');
        expect(customPlace.publicId, isNull);

        final mapboxPlace = places.singleWhere(
          (place) => place.name == 'Mapbox History',
        );
        expect(mapboxPlace.ownerUserId, isNull);
        expect(mapboxPlace.source, 'mapbox');
        expect(mapboxPlace.createdAt, '2026-01-05T00:00:00.000Z');
        expect(mapboxPlace.updatedAt, '2026-01-10T00:00:00.000Z');

        expect(favorites, hasLength(2));
        expect(
          favorites.any(
            (favorite) =>
                favorite.userId == 'user-1' &&
                favorite.placeId == customPlace.id,
          ),
          isTrue,
        );
        expect(
          favorites.any(
            (favorite) =>
                favorite.userId == 'user-1' &&
                favorite.placeId == mapboxPlace.id &&
                favorite.createdAt == '2026-01-05T00:00:00.000Z',
          ),
          isTrue,
        );

        expect(histories, hasLength(2));
        expect(
          histories.any(
            (history) =>
                history.userId == 'user-1' &&
                history.placeId == customPlace.id &&
                history.viewCount == 1,
          ),
          isTrue,
        );
        expect(
          histories.any(
            (history) =>
                history.userId == 'user-1' &&
                history.placeId == mapboxPlace.id &&
                history.firstViewedAt == '2026-01-09T00:00:00.000Z' &&
                history.lastViewedAt == '2026-01-10T00:00:00.000Z',
          ),
          isTrue,
        );
      },
    );
  });

  test(
    'migration from v5 to v6 preserves saved targets and tombstones',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 5,
        newVersion: 6,
        createOld: v5.DatabaseAtV5.new,
        createNew: v6.DatabaseAtV6.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch.insertAll(oldDb.users, [
            const v5.UsersData(
              id: 'user-1',
              email: 'juan@example.com',
              role: 'member',
              createdAt: '2026-01-01T00:00:00.000Z',
              updatedAt: '2026-01-01T00:00:00.000Z',
            ),
          ]);
          batch.insertAll(oldDb.places, [
            const v5.PlacesData(
              id: 'place-1',
              name: 'Mango Eatery',
              latitude: 10.3157,
              longitude: 123.8854,
              source: 'mapbox',
              createdAt: '2026-01-01T00:00:00.000Z',
              updatedAt: '2026-01-01T00:00:00.000Z',
            ),
          ]);
          batch.insertAll(oldDb.userFavorites, [
            const v5.UserFavoritesData(
              userId: 'user-1',
              placeId: 'place-1',
              createdAt: '2026-01-02T00:00:00.000Z',
              updatedAt: '2026-01-03T00:00:00.000Z',
              deletedAt: '2026-01-04T00:00:00.000Z',
            ),
          ]);
          batch.insertAll(oldDb.userHistories, [
            const v5.UserHistoriesData(
              userId: 'user-1',
              placeId: 'place-1',
              firstViewedAt: '2026-01-05T00:00:00.000Z',
              lastViewedAt: '2026-01-06T00:00:00.000Z',
              viewCount: 3,
              updatedAt: '2026-01-06T00:00:00.000Z',
            ),
          ]);
        },
        validateItems: (newDb) async {
          final favorites = await newDb.select(newDb.userFavorites).get();
          final histories = await newDb.select(newDb.userHistories).get();

          expect(favorites, hasLength(1));
          final favorite = favorites.single;
          expect(favorite.id, isNotEmpty);
          expect(favorite.userId, 'user-1');
          expect(favorite.placeId, 'place-1');
          expect(favorite.mapboxId, isNull);
          expect(favorite.name, isNull);
          expect(favorite.address, isNull);
          expect(favorite.latitude, isNull);
          expect(favorite.longitude, isNull);
          expect(favorite.createdAt, '2026-01-02T00:00:00.000Z');
          expect(favorite.updatedAt, '2026-01-03T00:00:00.000Z');
          expect(favorite.deletedAt, '2026-01-04T00:00:00.000Z');
          expect(favorite.rowVersion, isNull);

          expect(histories, hasLength(1));
          final history = histories.single;
          expect(history.id, isNotEmpty);
          expect(history.userId, 'user-1');
          expect(history.placeId, 'place-1');
          expect(history.viewCount, 3);
          expect(history.firstViewedAt, '2026-01-05T00:00:00.000Z');
          expect(history.lastViewedAt, '2026-01-06T00:00:00.000Z');
          expect(history.deletedAt, isNull);
          expect(history.rowVersion, isNull);
        },
      );
    },
  );
}
