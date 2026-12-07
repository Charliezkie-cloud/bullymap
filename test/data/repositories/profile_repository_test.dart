import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase db;
  late ProfileRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = ProfileRepository(db.profileDao);
  });

  tearDown(() => db.close());

  Profile profile({
    String firstName = 'Juan',
    String lastName = 'Dela Cruz',
    String email = 'juan@example.com',
    String? phone,
    String? location,
    DateTime? birthDate,
  }) {
    return Profile(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      location: location,
      birthDate: birthDate,
    );
  }

  test('returns null when no profile is stored', () async {
    expect(await repository.getProfile(), isNull);
  });

  test('inserts a new profile with a UUID v7 id and timestamps', () async {
    final saved = await repository.saveProfile(
      profile(phone: '09171234567', location: 'Cebu City'),
    );

    expect(saved.id, isNotNull);
    expect(UuidValue.fromString(saved.id!).version, 7);

    final row = await db.select(db.profiles).getSingle();
    expect(row.firstName, 'Juan');
    expect(row.lastName, 'Dela Cruz');
    expect(row.email, 'juan@example.com');
    expect(row.phone, '09171234567');
    expect(row.location, 'Cebu City');
    expect(row.createdAt, isNotNull);
    expect(row.updatedAt, isNotNull);
  });

  test('stores blank optional values as null', () async {
    await repository.saveProfile(
      const Profile(
        firstName: 'Juan',
        lastName: 'Dela Cruz',
        email: 'juan@example.com',
        middleName: '   ',
        suffix: '',
        phone: ' ',
        location: '  ',
      ),
    );

    final row = await db.select(db.profiles).getSingle();
    expect(row.middleName, isNull);
    expect(row.suffix, isNull);
    expect(row.phone, isNull);
    expect(row.location, isNull);
  });

  test('trims text before writing it', () async {
    await repository.saveProfile(
      profile(
        firstName: '  Juan ',
        lastName: ' Dela Cruz  ',
        email: ' a@b.co ',
      ),
    );

    final row = await db.select(db.profiles).getSingle();
    expect(row.firstName, 'Juan');
    expect(row.lastName, 'Dela Cruz');
    expect(row.email, 'a@b.co');
  });

  test('updates an existing profile and keeps its id', () async {
    final saved = await repository.saveProfile(profile());
    final updated = await repository.saveProfile(
      saved.copyWith(lastName: 'Santos', location: 'Manila'),
    );

    expect(updated.id, saved.id);

    final row = await db.select(db.profiles).getSingle();
    expect(row.id, saved.id);
    expect(row.lastName, 'Santos');
    expect(row.location, 'Manila');
  });

  test('returns the most recently updated profile', () async {
    await db.profileDao.insert(
      ProfilesCompanion.insert(
        firstName: 'Old',
        lastName: 'Profile',
        email: 'old@example.com',
        updatedAt: Value(DateTime(2024, 1, 1)),
      ),
    );
    await db.profileDao.insert(
      ProfilesCompanion.insert(
        firstName: 'New',
        lastName: 'Profile',
        email: 'new@example.com',
        updatedAt: Value(DateTime(2024, 2, 1)),
      ),
    );

    final loaded = await repository.getProfile();
    expect(loaded?.firstName, 'New');
  });

  test('rejects a duplicate email with a friendly message', () async {
    await repository.saveProfile(profile());
    final duplicate = profile(email: 'juan@example.com');

    await expectLater(
      repository.saveProfile(duplicate),
      throwsA(
        isA<ProfileDataException>().having(
          (error) => error.message,
          'message',
          contains('already used'),
        ),
      ),
    );
  });
}
