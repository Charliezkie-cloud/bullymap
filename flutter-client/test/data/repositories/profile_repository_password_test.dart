import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/features/profile/data/services/profile_api.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_token_store.dart';

class _FakeProfileApi extends ProfileApi {
  _FakeProfileApi({this.onChangePassword}) : super(Dio());

  Future<void> Function(
    String userId,
    String currentPassword,
    String newPassword,
    String confirmPassword,
  )?
  onChangePassword;

  @override
  Future<void> changePassword(
    String userId, {
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) {
    return onChangePassword!(
      userId,
      currentPassword,
      newPassword,
      confirmPassword,
    );
  }
}

void main() {
  late AppDatabase db;
  late AuthSession session;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    session = AuthSession(
      tokens: FakeTokenStore(),
      now: () => DateTime.utc(2026),
    );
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
    'signed-in password change uses the current account and values',
    () async {
      String? userId;
      String? currentPassword;
      String? newPassword;
      String? confirmPassword;
      final api = _FakeProfileApi(
        onChangePassword: (user, current, next, confirmation) async {
          userId = user;
          currentPassword = current;
          newPassword = next;
          confirmPassword = confirmation;
        },
      );
      final repository = ProfileRepository(
        db.profileDao,
        profileApi: api,
        authSession: session,
      );

      await repository.changePassword(
        currentPassword: 'old-password',
        newPassword: 'new-password',
        confirmPassword: 'new-password',
      );

      expect(userId, 'user-a');
      expect(currentPassword, 'old-password');
      expect(newPassword, 'new-password');
      expect(confirmPassword, 'new-password');
    },
  );

  test(
    'signed-out password change is rejected before calling the API',
    () async {
      var apiCalls = 0;
      final api = _FakeProfileApi(
        onChangePassword: (_, _, _, _) async => apiCalls++,
      );
      final repository = ProfileRepository(
        db.profileDao,
        profileApi: api,
        authSession: AuthSession(
          tokens: FakeTokenStore(),
          now: () => DateTime.utc(2026),
        ),
      );

      await expectLater(
        repository.changePassword(
          currentPassword: 'old-password',
          newPassword: 'new-password',
          confirmPassword: 'new-password',
        ),
        throwsA(
          isA<ProfileDataException>().having(
            (error) => error.message,
            'message',
            'Sign in to change your password.',
          ),
        ),
      );
      expect(apiCalls, 0);
    },
  );

  test('maps server password validation errors to the form fields', () async {
    final api = _FakeProfileApi(
      onChangePassword: (_, _, _, _) async {
        throw const ApiFailure(
          ApiFailureKind.validation,
          fieldErrors: {'currentPassword': 'Current password is incorrect.'},
        );
      },
    );
    final repository = ProfileRepository(
      db.profileDao,
      profileApi: api,
      authSession: session,
    );

    await expectLater(
      repository.changePassword(
        currentPassword: 'wrong-password',
        newPassword: 'new-password',
        confirmPassword: 'new-password',
      ),
      throwsA(
        isA<ProfileDataException>()
            .having(
              (error) => error.message,
              'message',
              'Check the highlighted password fields.',
            )
            .having(
              (error) => error.fieldErrors['currentPassword'],
              'currentPassword error',
              'Current password is incorrect.',
            ),
      ),
    );
  });
}
