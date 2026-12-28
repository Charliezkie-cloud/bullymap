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

class _FakeSignUpApi extends AuthApi {
  _FakeSignUpApi(this._onRegister) : super(Dio());

  final Future<AuthLoginResult> Function(
    String password,
    String confirmPassword,
    Profile profile,
  )
  _onRegister;

  @override
  Future<AuthLoginResult> register({
    required String password,
    required String confirmPassword,
    required Profile profile,
  }) {
    return _onRegister(password, confirmPassword, profile);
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

  test(
    'sign-up completes the session, caches the profile, and sends credentials',
    () async {
      await profiles.saveProfile(
        const Profile(
          firstName: 'Local',
          lastName: 'Profile',
          email: 'local@example.com',
        ),
      );
      final store = FakeTokenStore();
      final session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
      String? capturedPassword;
      String? capturedConfirmation;
      Profile? capturedProfile;
      final repository = AuthRepository(
        api: _FakeSignUpApi((password, confirmPassword, profile) async {
          capturedPassword = password;
          capturedConfirmation = confirmPassword;
          capturedProfile = profile;
          return AuthLoginResult(
            session: StoredSession(
              accessToken: 'token-a',
              userId: 'user-a',
              expiresAt: DateTime.utc(2027),
            ),
            profile: serverProfile,
          );
        }),
        profiles: profiles,
        session: session,
        isConfigured: true,
      );
      const submitted = Profile(
        firstName: 'Juan',
        lastName: 'Dela Cruz',
        email: 'juan@example.com',
      );

      await repository.signUp(
        password: 'secret123',
        confirmPassword: 'secret123',
        profile: submitted,
      );

      expect(capturedPassword, 'secret123');
      expect(capturedConfirmation, 'secret123');
      expect(capturedProfile, submitted);
      expect(session.isSignedIn, isTrue);
      expect(store.value?.accessToken, 'token-a');
      final row = await db.select(db.profiles).getSingle();
      final user = await db.select(db.users).getSingle();
      expect(row.firstName, 'Juan');
      expect(user.email, 'juan@example.com');
    },
  );

  test('sign-up validation failure leaves the local profile and session intact', () async {
    await profiles.saveProfile(
      const Profile(
        firstName: 'Local',
        lastName: 'Profile',
        email: 'local@example.com',
      ),
    );
    final store = FakeTokenStore();
    final session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
    final repository = AuthRepository(
      api: _FakeSignUpApi(
        (_, _, _) async => throw const ApiFailure(
          ApiFailureKind.validation,
          fieldErrors: {'confirmPassword': 'Passwords do not match.'},
        ),
      ),
      profiles: profiles,
      session: session,
      isConfigured: true,
    );

    await expectLater(
      repository.signUp(
        password: 'secret123',
        confirmPassword: 'different',
        profile: const Profile(
          firstName: 'Juan',
          lastName: 'Dela Cruz',
          email: 'juan@example.com',
        ),
      ),
      throwsA(
        isA<AuthSignUpException>()
            .having(
              (error) => error.message,
              'message',
              'Check your sign-up details and try again.',
            )
            .having(
              (error) => error.fieldErrors['confirmPassword'],
              'confirm password error',
              'Passwords do not match.',
            ),
      ),
    );

    expect(session.isSignedIn, isFalse);
    expect(store.value, isNull);
    final row = await db.select(db.profiles).getSingle();
    expect(row.firstName, 'Local');
  });

  test('sign-up session failure restores the previous local profile', () async {
    await profiles.saveProfile(
      const Profile(
        firstName: 'Local',
        lastName: 'Profile',
        email: 'local@example.com',
      ),
    );
    final store = FakeTokenStore()..failSave = true;
    final session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
    final repository = AuthRepository(
      api: _FakeSignUpApi(
        (_, _, _) async => AuthLoginResult(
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
      repository.signUp(
        password: 'secret123',
        confirmPassword: 'secret123',
        profile: const Profile(
          firstName: 'Juan',
          lastName: 'Dela Cruz',
          email: 'juan@example.com',
        ),
      ),
      throwsA(
        isA<AuthSignUpException>().having(
          (error) => error.message,
          'message',
          "Your account was created, but we couldn't save your session on this device. Sign in to continue.",
        ),
      ),
    );

    expect(session.isSignedIn, isFalse);
    expect(store.value, isNull);
    final row = await db.select(db.profiles).getSingle();
    expect(row.firstName, 'Local');
  });
}
