import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/auth_interceptor.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_client_adapter.dart';
import '../../support/fake_token_store.dart';

void main() {
  final stored = StoredSession(
    accessToken: 'token-a',
    userId: 'user-a',
    expiresAt: DateTime.utc(2027),
  );

  test('adds the bearer token to API requests', () async {
    final store = FakeTokenStore();
    final session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
    await session.completeSignIn(stored);
    final adapter = FakeHttpClientAdapter(
      (_) async => jsonResponse({'ok': true}),
    );
    final dio = fakeDio(adapter)..interceptors.add(AuthInterceptor(session));

    await dio.get<Object?>('/api/profiles/user-a');

    expect(adapter.requests.single.headers['Authorization'], 'Bearer token-a');
  });

  test(
    'anonymous login requests do not carry or react to bearer tokens',
    () async {
      final store = FakeTokenStore();
      final session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
      await session.completeSignIn(stored);
      final adapter = FakeHttpClientAdapter(
        (_) async =>
            jsonResponse({'title': 'Invalid credentials'}, statusCode: 401),
      );
      final dio = fakeDio(adapter)..interceptors.add(AuthInterceptor(session));

      await expectLater(
        dio.post<Object?>(
          '/api/auth/login',
          options: Options(extra: {AuthInterceptor.skipAuthKey: true}),
        ),
        throwsA(isA<DioException>()),
      );

      expect(
        adapter.requests.single.headers.containsKey('Authorization'),
        isFalse,
      );
      expect(store.value, isNotNull);
      expect(session.isSignedIn, isTrue);
    },
  );

  test(
    'an authenticated 401 expires the matching session without retrying',
    () async {
      final store = FakeTokenStore();
      final session = AuthSession(tokens: store, now: () => DateTime.utc(2026));
      await session.completeSignIn(stored);
      final adapter = FakeHttpClientAdapter(
        (_) async => jsonResponse({'title': 'Unauthorized'}, statusCode: 401),
      );
      final dio = fakeDio(adapter)..interceptors.add(AuthInterceptor(session));

      await expectLater(
        dio.get<Object?>('/api/profiles/user-a'),
        throwsA(isA<DioException>()),
      );

      expect(adapter.requests, hasLength(1));
      expect(store.value, isNull);
      expect(
        session.state.value,
        const AuthState.signedOut(sessionExpired: true),
      );
    },
  );
}
