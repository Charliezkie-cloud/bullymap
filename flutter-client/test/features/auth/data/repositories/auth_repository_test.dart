import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/features/auth/data/models/auth_login_result.dart';
import 'package:bullymap/features/auth/data/repositories/auth_repository.dart';
import 'package:bullymap/features/auth/data/services/auth_api.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/fake_token_store.dart';

class _FakeAuthApi extends AuthApi {
  _FakeAuthApi(this._onLogin) : super(Dio());

  final Future<AuthLoginResult> Function(String email, String password)
  _onLogin;

  @override
  Future<AuthLoginResult> login({
    required String email,
    required String password,
  }) {
    return _onLogin(email, password);
  }
}

void main() {
  late AppDatabase db;
  late ProfileRepository profiles;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    profiles = ProfileRepository(db.profileDao);
  });

  tearDown(() => db.close());

  final serverProfile = const Profile(
    id: 'user-a',
    firstName: 'Juan',
    lastName: 'Dela Cruz',
    email: 'juan@example.com',
  );

  test('sign-in replaces the local profile before storing the token', () async {
    final seeded = await profiles.saveProfile(
      const Profile(
        firstName: 'Local',
        lastName: 'Profile',
        email: 'local@example.com',
      ),
    );
    final store = FakeTokenStore();
    final session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
    final repository = AuthRepository(
      api: _FakeAuthApi(
        (_, _) async => AuthLoginResult(
          session: StoredSession(
            accessToken: 'token-a',
            userId: 'user-a',
            expiresAt: DateTime.utc(2027),
          ),
          profile: serverProfile,
        ),
      ),
      profiles: profiles,
      session: session,
      isConfigured: true,
    );

    await repository.signIn(email: 'juan@example.com', password: 'pass');

    expect(session.isSignedIn, isTrue);
    expect(store.value?.accessToken, 'token-a');
    final row = await db.select(db.profiles).getSingle();
    final user = await db.select(db.users).getSingle();
    expect(row.userId, seeded.id);
    expect(row.firstName, 'Juan');
    expect(user.email, 'juan@example.com');
  });

  test('sign-in failure leaves the previous local profile intact', () async {
    final seeded = await profiles.saveProfile(
      const Profile(
        firstName: 'Local',
        lastName: 'Profile',
        email: 'local@example.com',
      ),
    );
    final store = FakeTokenStore()..failSave = true;
    final session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
    final repository = AuthRepository(
      api: _FakeAuthApi(
        (_, _) async => AuthLoginResult(
          session: StoredSession(
            accessToken: 'token-a',
            userId: 'user-a',
            expiresAt: DateTime.utc(2027),
          ),
          profile: serverProfile,
        ),
      ),
      profiles: profiles,
      session: session,
      isConfigured: true,
    );

    await expectLater(
      repository.signIn(email: 'juan@example.com', password: 'pass'),
      throwsA(isA<AuthSignInException>()),
    );

    expect(session.isSignedIn, isFalse);
    final row = await db.select(db.profiles).getSingle();
    expect(row.userId, seeded.id);
    expect(row.firstName, 'Local');
  });

  test(
    'invalid credentials do not create a session or touch the cache',
    () async {
      final store = FakeTokenStore();
      final session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
      final repository = AuthRepository(
        api: _FakeAuthApi(
          (_, _) async => throw const ApiFailure(ApiFailureKind.unauthorized),
        ),
        profiles: profiles,
        session: session,
        isConfigured: true,
      );

      await expectLater(
        repository.signIn(email: 'juan@example.com', password: 'wrong'),
        throwsA(
          isA<AuthSignInException>().having(
            (error) => error.message,
            'message',
            'Incorrect email or password.',
          ),
        ),
      );

      expect(session.isSignedIn, isFalse);
      expect(store.value, isNull);
      expect(await db.select(db.profiles).get(), isEmpty);
    },
  );
}
