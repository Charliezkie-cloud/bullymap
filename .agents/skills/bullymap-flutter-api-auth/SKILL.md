---
name: bullymap-flutter-api-auth
description: "Use when writing or reviewing Bully Map Flutter code that calls the ASP.NET Core API: Dio setup, JWT auth, refresh tokens, secure storage, login, logout, uploads and offline sync."
---

# Bully Map: API calls with JWT auth

## Stack
- `dio` for HTTP, `flutter_secure_storage` (stable release) for tokens
- Riverpod for wiring, Drift for local data
- Backend: ASP.NET Core Web API with JWT

## Check the backend first
Read the Auth controller before writing code. Confirm routes, request and response field names, and whether a refresh endpoint exists. Never guess them. The paths and fields below are placeholders.

- Refresh endpoint exists: use the interceptor below.
- JWT only: recommend adding refresh tokens. Until then, on 401 for the current token, delete it and emit session expired. No refresh or retry.

## Structure
```
lib/
  core/network/   dio_provider.dart, auth_interceptor.dart, token_store.dart
  features/<name>/data/   <name>_api.dart, <name>_repository.dart
```
UI -> provider -> repository -> API class -> Dio. Widgets never call Dio.

## Token store
```dart
class TokenStore {
  TokenStore(this._s);
  final FlutterSecureStorage _s;

  Future<String?> get access => _s.read(key: 'access');
  Future<String?> get refresh => _s.read(key: 'refresh');

  Future<void> save(String access, String refresh) async {
    await _s.write(key: 'access', value: access);
    await _s.write(key: 'refresh', value: refresh);
  }

  Future<void> clear() async {
    await _s.delete(key: 'access');
    await _s.delete(key: 'refresh');
  }
}
```

## Interceptor
```dart
class AuthInterceptor extends QueuedInterceptorsWrapper {
  AuthInterceptor(this._tokens, this._plain, this._onSessionExpired);
  final TokenStore _tokens;
  final Dio _plain; // no interceptors, avoids deadlock
  final void Function() _onSessionExpired;
  static const _refreshPath = '/api/auth/refresh';

  @override
  void onRequest(RequestOptions o, RequestInterceptorHandler h) async {
    final token = await _tokens.access;
    if (token != null) o.headers['Authorization'] = 'Bearer $token';
    h.next(o);
  }

  @override
  void onError(DioException e, ErrorInterceptorHandler h) async {
    final req = e.requestOptions;
    final sent = req.headers['Authorization'];
    // Skip non-401s and anonymous calls such as a failed login
    if (e.response?.statusCode != 401 || sent == null) return h.next(e);

    try {
      var token = await _tokens.access;
      if (token == null) return h.next(e); // already logged out

      // Refresh only if another request has not already done it
      if (sent == 'Bearer $token') {
        final refresh = await _tokens.refresh;
        if (refresh == null) return h.next(e);
        final res = await _plain.post(_refreshPath, data: {'refreshToken': refresh});
        token = res.data['accessToken'] as String;
        await _tokens.save(token, res.data['refreshToken'] as String);
      }

      req.headers['Authorization'] = 'Bearer $token';
      if (req.data is FormData) req.data = (req.data as FormData).clone();
      h.resolve(await _plain.fetch(req));
    } on DioException catch (err) {
      // Log out only when the server rejects the refresh token
      if (err.requestOptions.path == _refreshPath &&
          err.response?.statusCode == 401) {
        await _tokens.clear();
        _onSessionExpired();
      }
      h.next(err);
    }
  }
}
```

## Wiring
```dart
const _baseUrl = String.fromEnvironment('API_BASE_URL');

final tokenStoreProvider =
    Provider((ref) => TokenStore(const FlutterSecureStorage()));

final sessionExpiredProvider = Provider((ref) {
  final c = StreamController<void>.broadcast();
  ref.onDispose(c.close);
  return c;
});

final dioProvider = Provider((ref) {
  final options = BaseOptions(
    baseUrl: _baseUrl,
    connectTimeout: const Duration(seconds: 10),
    sendTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 20),
  );
  final expired = ref.watch(sessionExpiredProvider);
  return Dio(options)
    ..interceptors.add(AuthInterceptor(
      ref.watch(tokenStoreProvider),
      Dio(options),
      () => expired.add(null),
    ));
});
```
The auth state notifier listens to `sessionExpiredProvider`. Run with `--dart-define=API_BASE_URL=https://...`.

## Offline-first rules
- Map and navigation must work with no account, no network and an expired session.
- Write favorites and history to Drift first, with a pending-changes (outbox) row in the same transaction.
- Sync the outbox in order. Remove a row only after the server confirms it.
- Send a client-generated ID with every create so the server can ignore repeats.
- Offline, timeout or 5xx: keep the row and retry later with backoff. Other 4xx: mark it failed and show the user.
- On logout or account switch, never sync one user's outbox under another account.

## Errors
Repositories convert `DioException` into app-level failures (offline, unauthorized, validation, server). The UI never shows raw exception text.

## Security
- HTTPS only in release builds.
- No AWS keys or signing keys in the app. Upload through the API or short-lived presigned URLs, using a Dio without the auth interceptor for presigned URLs.
- Never log tokens, passwords or auth request bodies.
- Exclude secure storage from Android Auto Backup.
- iOS Keychain can survive uninstall: clear tokens on first launch.
- Logout revokes the refresh token on the server, then clears local tokens even if that call fails.
- Server: access token about 15 minutes, refresh token about 30 days, stored hashed, rotated on use.

## Tests
- Several parallel 401s cause exactly one refresh.
- Refresh rejected: tokens cleared, session expired emitted.
- Refresh fails offline: tokens kept.
- Wrong login password: no refresh attempt.
- Upload retried after refresh succeeds.