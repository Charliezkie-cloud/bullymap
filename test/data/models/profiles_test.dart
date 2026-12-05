import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<int> insertProfile({String email = 'juan@example.com'}) {
    return db
        .into(db.profiles)
        .insert(
          ProfilesCompanion.insert(
            firstName: 'Juan',
            lastName: 'Dela Cruz',
            email: email,
          ),
        );
  }

  test('fills a UUID v7 id and timestamps on insert', () async {
    await insertProfile();

    final row = await db.select(db.profiles).getSingle();

    expect(UuidValue.fromString(row.id).version, 7);
    expect(row.createdAt, isNotNull);
    expect(row.updatedAt, isNotNull);
  });

  test('keeps optional fields null when omitted', () async {
    await insertProfile();

    final row = await db.select(db.profiles).getSingle();

    expect(row.middleName, isNull);
    expect(row.suffix, isNull);
    expect(row.birthDate, isNull);
    expect(row.phone, isNull);
    expect(row.location, isNull);
  });

  test('rejects a duplicate email', () async {
    await insertProfile();

    await expectLater(
      insertProfile(),
      throwsA(
        predicate((error) => '$error'.contains('UNIQUE constraint failed')),
      ),
    );
  });
}
