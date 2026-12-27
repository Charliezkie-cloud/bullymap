import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/user_role.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<String> insertProfile({String email = 'juan@example.com'}) async {
    final id = const Uuid().v7();
    await db.profileDao.insertProfile(
      user: UsersCompanion.insert(
        id: Value(id),
        email: email,
        role: UserRole.member,
      ),
      profile: ProfilesCompanion.insert(
        userId: id,
        firstName: 'Juan',
        lastName: 'Dela Cruz',
      ),
    );
    return id;
  }

  test('fills a UUID v7 id and timestamps on insert', () async {
    final id = await insertProfile();

    final user = await db.select(db.users).getSingle();
    final profile = await db.select(db.profiles).getSingle();

    expect(user.id, id);
    expect(UuidValue.fromString(user.id).version, 7);
    expect(user.createdAt, isNotNull);
    expect(user.updatedAt, isNotNull);
    expect(profile.userId, user.id);
    expect(profile.createdAt, isNotNull);
    expect(profile.updatedAt, isNotNull);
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
