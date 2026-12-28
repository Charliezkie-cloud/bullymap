import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_token_store.dart';

void main() {
  final now = DateTime.utc(2026, 12, 28, 4);
  StoredSession stored({String token = 'token-a'}) {
    return StoredSession(
      accessToken: token,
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
    'completeSignIn persists the session before publishing signed-in state',
    () async {
      final store = FakeTokenStore();
      final session = AuthSession(tokens: store, now: () => now);
      final states = <AuthState>[];
      session.state.addListener(() => states.add(session.state.value));

      await session.completeSignIn(stored());

      expect(store.value?.accessToken, 'token-a');
      expect(session.isSignedIn, isTrue);
      expect(session.currentSession?.userId, 'user-a');
      expect(states, [const AuthState.signedIn('user-a')]);
    },
  );

  test(
    'expireIfCurrent clears only the matching token and emits once',
    () async {
      final store = FakeTokenStore();
      final session = AuthSession(tokens: store, now: () => now);
      await session.completeSignIn(stored());
      var notifications = 0;
      session.state.addListener(() => notifications++);

      await Future.wait([
        session.expireIfCurrent('token-a'),
        session.expireIfCurrent('token-a'),
      ]);

      expect(store.value, isNull);
      expect(store.clears, 1);
      expect(
        session.state.value,
        const AuthState.signedOut(sessionExpired: true),
      );
      expect(notifications, 1);
    },
  );

  test('expireIfCurrent ignores an old token after a newer sign-in', () async {
    final store = FakeTokenStore();
    final session = AuthSession(tokens: store, now: () => now);
    await session.completeSignIn(stored(token: 'token-b'));

    await session.expireIfCurrent('token-a');

    expect(store.value?.accessToken, 'token-b');
    expect(session.isSignedIn, isTrue);
  });

  test('signOut clears tokens and keeps the cache untouched', () async {
    final store = FakeTokenStore();
    final session = AuthSession(tokens: store, now: () => now);
    await session.completeSignIn(stored());

    await session.signOut();

    expect(store.value, isNull);
    expect(session.state.value, const AuthState.signedOut());
  });

  test('restore clears an expired session', () async {
    final store = FakeTokenStore()
      ..value = StoredSession(
        accessToken: 'expired',
        userId: 'user-a',
        expiresAt: now.subtract(const Duration(minutes: 1)),
      );
    final session = AuthSession(tokens: store, now: () => now);

    await session.restore();

    expect(store.value, isNull);
    expect(session.state.value, const AuthState.signedOut());
  });

  test('restore clears keychain leftovers on a fresh install', () async {
    SharedPreferences.setMockInitialValues({});
    final store = FakeTokenStore()..value = stored();
    final session = AuthSession(tokens: store, now: () => now);

    await session.restore();

    expect(store.value, isNull);
    expect(session.isSignedIn, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('secure_storage_initialized'), isTrue);
  });
}
