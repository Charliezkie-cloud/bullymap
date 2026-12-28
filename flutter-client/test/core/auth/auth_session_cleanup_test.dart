import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_token_store.dart';

void main() {
  final now = DateTime.utc(2026, 12, 28, 4);

  StoredSession stored() {
    return StoredSession(
      accessToken: 'token-a',
      userId: 'user-a',
      expiresAt: now.add(const Duration(hours: 1)),
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'secure_storage_initialized': true,
    });
  });

  test(
    'signOut clears local account data before publishing signed-out',
    () async {
      final session = AuthSession(tokens: FakeTokenStore(), now: () => now);
      final calls = <AuthState>[];
      session.onSignedOut = () async {
        calls.add(session.state.value);
      };
      await session.completeSignIn(stored());

      await session.signOut();

      expect(calls, [const AuthState.signedIn('user-a')]);
      expect(session.state.value, const AuthState.signedOut());
    },
  );

  test('session expiry clears local account data before publishing', () async {
    final session = AuthSession(tokens: FakeTokenStore(), now: () => now);
    final calls = <AuthState>[];
    session.onSignedOut = () async {
      calls.add(session.state.value);
    };
    await session.completeSignIn(stored());

    await session.expireIfCurrent('token-a');

    expect(calls, [const AuthState.signedIn('user-a')]);
    expect(
      session.state.value,
      const AuthState.signedOut(sessionExpired: true),
    );
  });

  test('restore clears local account data for an expired session', () async {
    final store = FakeTokenStore()
      ..value = StoredSession(
        accessToken: 'expired',
        userId: 'user-a',
        expiresAt: now.subtract(const Duration(minutes: 1)),
      );
    final session = AuthSession(tokens: store, now: () => now);
    var cleared = 0;
    session.onSignedOut = () async {
      cleared++;
    };

    await session.restore();

    expect(cleared, 1);
    expect(session.state.value, const AuthState.signedOut());
  });

  test('restore clears local account data when no session remains', () async {
    final session = AuthSession(tokens: FakeTokenStore(), now: () => now);
    var cleared = 0;
    session.onSignedOut = () async {
      cleared++;
    };

    await session.restore();

    expect(cleared, 1);
  });
}
