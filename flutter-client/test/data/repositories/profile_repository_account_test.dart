import 'dart:async';

import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/features/profile/data/services/profile_api.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_token_store.dart';

class _FakeProfileApi extends ProfileApi {
  _FakeProfileApi({this.fetch, this.update}) : super(Dio());

  Future<Profile> Function(String userId)? fetch;
  Future<Profile> Function(String userId, Profile profile)? update;

  @override
  Future<Profile> fetchProfile(String userId) => fetch!(userId);

  @override
  Future<Profile> updateProfile(String userId, Profile profile) {
    return update!(userId, profile);
  }
}

void main() {
  late AppDatabase db;
  late ProfileRepository localProfiles;
  late AuthSession session;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    localProfiles = ProfileRepository(db.profileDao);
    final store = FakeTokenStore();
    session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
    await session.completeSignIn(
      StoredSession(
        accessToken: 'token-a',
        userId: 'user-a',
        expiresAt: DateTime.utc(2027),
      ),
    );
  });

  tearDown(() => db.close());

  test(
    'signed-in load falls back to the cached profile when offline',
    () async {
      await localProfiles.saveProfile(
        const Profile(
          firstName: 'Cached',
          lastName: 'Profile',
          email: 'cached@example.com',
        ),
      );
      final api = _FakeProfileApi(
        fetch: (_) async => throw const ApiFailure(ApiFailureKind.offline),
      );
      final repository = ProfileRepository(
        db.profileDao,
        profileApi: api,
        authSession: session,
      );

      final profile = await repository.getProfile();

      expect(profile?.firstName, 'Cached');
    },
  );

  test(
    'signed-in save updates the cache and returns the server result',
    () async {
      final api = _FakeProfileApi(
        update: (_, _) async => const Profile(
          id: 'user-a',
          firstName: 'Server',
          lastName: 'Result',
          email: 'server@example.com',
          location: 'Manila',
        ),
      );
      final repository = ProfileRepository(
        db.profileDao,
        profileApi: api,
        authSession: session,
      );

      final saved = await repository.saveProfile(
        const Profile(
          firstName: 'Client',
          lastName: 'Value',
          email: 'client@example.com',
        ),
      );

      expect(saved.firstName, 'Server');
      final row = await db.select(db.profiles).getSingle();
      expect(row.firstName, 'Server');
      expect(row.location, 'Manila');
    },
  );

  test('signed-in save failure does not change the cached profile', () async {
    await localProfiles.saveProfile(
      const Profile(
        firstName: 'Cached',
        lastName: 'Profile',
        email: 'cached@example.com',
      ),
    );
    final api = _FakeProfileApi(
      update: (_, _) async => throw const ApiFailure(ApiFailureKind.server),
    );
    final repository = ProfileRepository(
      db.profileDao,
      profileApi: api,
      authSession: session,
    );

    await expectLater(
      repository.saveProfile(
        const Profile(
          firstName: 'Changed',
          lastName: 'Value',
          email: 'changed@example.com',
        ),
      ),
      throwsA(isA<ProfileDataException>()),
    );

    final row = await db.select(db.profiles).getSingle();
    expect(row.firstName, 'Cached');
  });

  test('a response for an old account is not returned or cached', () async {
    final completer = Completer<Profile>();
    final api = _FakeProfileApi(fetch: (_) => completer.future);
    final repository = ProfileRepository(
      db.profileDao,
      profileApi: api,
      authSession: session,
    );

    final loading = repository.getProfile();
    await session.signOut();
    await session.completeSignIn(
      StoredSession(
        accessToken: 'token-b',
        userId: 'user-b',
        expiresAt: DateTime.utc(2027),
      ),
    );
    completer.complete(
      const Profile(
        id: 'user-a',
        firstName: 'Old',
        lastName: 'Account',
        email: 'old@example.com',
      ),
    );

    await expectLater(loading, throwsA(isA<ProfileDataException>()));
    expect(await db.select(db.profiles).get(), isEmpty);
  });

  test('validation errors are carried to the form as field errors', () async {
    final api = _FakeProfileApi(
      update: (_, _) async => throw const ApiFailure(
        ApiFailureKind.validation,
        fieldErrors: {'phone': 'Phone must be E.164.'},
      ),
    );
    final repository = ProfileRepository(
      db.profileDao,
      profileApi: api,
      authSession: session,
    );

    await expectLater(
      repository.saveProfile(
        const Profile(
          firstName: 'Juan',
          lastName: 'Dela Cruz',
          email: 'juan@example.com',
        ),
      ),
      throwsA(
        isA<ProfileDataException>().having(
          (error) => error.fieldErrors['phone'],
          'phone error',
          'Phone must be E.164.',
        ),
      ),
    );
  });
}
