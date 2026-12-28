import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StoredSession {
  const StoredSession({
    required this.accessToken,
    required this.userId,
    required this.expiresAt,
  });

  final String accessToken;
  final String userId;
  final DateTime expiresAt;
}

abstract interface class TokenStore {
  Future<StoredSession?> read();
  Future<void> save(StoredSession session);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? FlutterSecureStorage();

  static const _accessTokenKey = 'bullymap.auth.access_token';
  static const _userIdKey = 'bullymap.auth.user_id';
  static const _expiresAtKey = 'bullymap.auth.expires_at';

  final FlutterSecureStorage _storage;

  @override
  Future<StoredSession?> read() async {
    final values = await Future.wait([
      _storage.read(key: _accessTokenKey),
      _storage.read(key: _userIdKey),
      _storage.read(key: _expiresAtKey),
    ]);
    final accessToken = values[0];
    final userId = values[1];
    final rawExpiresAt = values[2];
    if (accessToken == null || userId == null || rawExpiresAt == null) {
      return null;
    }

    final expiresAt = DateTime.tryParse(rawExpiresAt);
    if (expiresAt == null || accessToken.isEmpty || userId.isEmpty) {
      await clear();
      return null;
    }

    return StoredSession(
      accessToken: accessToken,
      userId: userId,
      expiresAt: expiresAt.toUtc(),
    );
  }

  @override
  Future<void> save(StoredSession session) async {
    try {
      await Future.wait([
        _storage.write(key: _accessTokenKey, value: session.accessToken),
        _storage.write(key: _userIdKey, value: session.userId),
        _storage.write(
          key: _expiresAtKey,
          value: session.expiresAt.toUtc().toIso8601String(),
        ),
      ]);
    } catch (_) {
      await clear();
      rethrow;
    }
  }

  @override
  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: _accessTokenKey),
      _storage.delete(key: _userIdKey),
      _storage.delete(key: _expiresAtKey),
    ]);
  }
}
