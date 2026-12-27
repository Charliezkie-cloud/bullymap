import 'package:bullymap/data/datasources/local/app_database.dart';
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
}
