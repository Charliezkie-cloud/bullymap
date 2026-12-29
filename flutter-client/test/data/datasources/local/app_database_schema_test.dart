import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/user_role.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  test('registers the backend-named entity tables', () async {
    final rows = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    final names = rows.map((row) => row.data['name']).toSet();

    expect(
      names,
      containsAll({
        'Users',
        'Profiles',
        'Categories',
        'Places',
        'PlaceSubmissions',
        'UserFavorites',
        'UserHistories',
      }),
    );
    expect(
      names.intersection({
        'custom_locations',
        'favorites',
        'history',
        'profiles',
      }),
      isEmpty,
    );
  });

  test('seeds the backend category codes', () async {
    final rows = await db.select(db.categories).get();

    expect(rows, hasLength(10));
    expect(
      rows.map((category) => category.code),
      containsAll([
        'RESTAURANTS',
        'GAS_STATIONS',
        'HOTELS',
        'PARKING',
        'SCHOOL',
        'BAR',
        'SALON',
        'MARKET',
        'MALL',
        'STORE',
      ]),
    );
  });

  test('enforces the local foreign keys', () async {
    final enabled = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(enabled.data.values.single, 1);

    final keys = await db
        .customSelect('PRAGMA foreign_key_list("Places")')
        .get();
    expect(
      keys.map((row) => row.data['table']),
      containsAll(['Users', 'Categories']),
    );

    await expectLater(
      db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              userId: 'missing-user',
              firstName: 'Juan',
              lastName: 'Dela Cruz',
            ),
          ),
      throwsA(
        predicate((error) => '$error'.contains('FOREIGN KEY constraint')),
      ),
    );
  });

  test('exposes the favorite and history target snapshot columns', () async {
    final favoriteColumns = await db
        .customSelect('PRAGMA table_info("UserFavorites")')
        .get();
    final historyColumns = await db
        .customSelect('PRAGMA table_info("UserHistories")')
        .get();

    final expected = {
      'id',
      'user_id',
      'place_id',
      'mapbox_id',
      'name',
      'address',
      'latitude',
      'longitude',
      'updated_at',
      'deleted_at',
      'row_version',
    };
    expect(
      favoriteColumns.map((row) => row.data['name']).toSet(),
      containsAll(expected),
    );
    expect(
      historyColumns.map((row) => row.data['name']).toSet(),
      containsAll([
        ...expected,
        'first_viewed_at',
        'last_viewed_at',
        'view_count',
      ]),
    );
  });

  test('enforces favorite target and snapshot rules', () async {
    await db
        .into(db.users)
        .insert(
          UsersCompanion.insert(
            email: 'juan@example.com',
            role: UserRole.member,
          ),
        );
    final user = await db.select(db.users).getSingle();
    final now = DateTime.utc(2026, 1, 1);

    await expectLater(
      db
          .into(db.userFavorites)
          .insert(
            UserFavoritesCompanion.insert(
              userId: user.id,
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          ),
      throwsA(predicate((error) => '$error'.contains('CHECK constraint'))),
    );

    await expectLater(
      db
          .into(db.userFavorites)
          .insert(
            UserFavoritesCompanion.insert(
              userId: user.id,
              mapboxId: const Value('poi.invalid'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          ),
      throwsA(predicate((error) => '$error'.contains('CHECK constraint'))),
    );

    await db
        .into(db.userFavorites)
        .insert(
          UserFavoritesCompanion.insert(
            userId: user.id,
            mapboxId: const Value('poi.valid'),
            name: const Value('Mango'),
            latitude: const Value(10.3157),
            longitude: const Value(123.8854),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    await expectLater(
      db
          .into(db.userFavorites)
          .insert(
            UserFavoritesCompanion.insert(
              userId: user.id,
              mapboxId: const Value('poi.valid'),
              name: const Value('Mango'),
              latitude: const Value(10.3157),
              longitude: const Value(123.8854),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          ),
      throwsA(predicate((error) => '$error'.contains('UNIQUE constraint'))),
    );
  });

  test('enforces history view and snapshot rules', () async {
    await db
        .into(db.users)
        .insert(
          UsersCompanion.insert(
            email: 'juan@example.com',
            role: UserRole.member,
          ),
        );
    final user = await db.select(db.users).getSingle();
    final now = DateTime.utc(2026, 1, 1);

    await expectLater(
      db
          .into(db.userHistories)
          .insert(
            UserHistoriesCompanion.insert(
              userId: user.id,
              mapboxId: const Value('poi.valid'),
              name: const Value('Mango'),
              latitude: const Value(10.3157),
              longitude: const Value(123.8854),
              viewCount: const Value(0),
            ),
          ),
      throwsA(predicate((error) => '$error'.contains('CHECK constraint'))),
    );

    await expectLater(
      db
          .into(db.userHistories)
          .insert(
            UserHistoriesCompanion.insert(
              userId: user.id,
              firstViewedAt: Value(now),
              lastViewedAt: Value(now),
              updatedAt: Value(now),
            ),
          ),
      throwsA(predicate((error) => '$error'.contains('CHECK constraint'))),
    );
  });
}
