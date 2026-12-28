import 'dart:async';

import 'package:bullymap/core/network/token_store.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

@immutable
class AuthState {
  const AuthState.signedOut({this.sessionExpired = false})
    : isSignedIn = false,
      userId = null;

  const AuthState.signedIn(this.userId)
    : isSignedIn = true,
      sessionExpired = false;

  final bool isSignedIn;
  final String? userId;
  final bool sessionExpired;

  @override
  bool operator ==(Object other) {
    return other is AuthState &&
        other.isSignedIn == isSignedIn &&
        other.userId == userId &&
        other.sessionExpired == sessionExpired;
  }

  @override
  int get hashCode => Object.hash(isSignedIn, userId, sessionExpired);
}

class AuthSession {
  AuthSession({required TokenStore tokens, DateTime Function()? now})
    : this._(tokens, now: now);

  AuthSession._(this._tokens, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static final AuthSession instance = AuthSession(tokens: SecureTokenStore());

  static const _secureStorageInitializedKey = 'secure_storage_initialized';

  final TokenStore _tokens;
  final DateTime Function() _now;
  final ValueNotifier<AuthState> state = ValueNotifier(
    const AuthState.signedOut(),
  );

  /// Runs before the signed-out state is published so cached account data
  /// cannot be reloaded while signed out.
  Future<void> Function()? onSignedOut;

  StoredSession? _session;
  Future<void> _pending = Future.value();

  bool get isSignedIn => state.value.isSignedIn;

  StoredSession? get currentSession => _session;

  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(_secureStorageInitializedKey) ?? false)) {
        await _tokens.clear();
        await prefs.setBool(_secureStorageInitializedKey, true);
      }

      final stored = await _tokens.read();
      if (stored == null) {
        await _clearLocalAccount();
        _signOutLocally();
        return;
      }
      if (!stored.expiresAt.isAfter(_now().toUtc())) {
        await _clearTokensAfterExpiry();
        await _clearLocalAccount();
        _signOutLocally();
        return;
      }

      _session = stored;
      state.value = AuthState.signedIn(stored.userId);
    } catch (_) {
      debugPrint('Could not restore auth session.');
      await _clearTokensBestEffort();
      await _clearLocalAccount();
      _signOutLocally();
    }
  }

  Future<void> completeSignIn(StoredSession session) {
    return _run(() async {
      await _tokens.save(session);
      _session = session;
      state.value = AuthState.signedIn(session.userId);
    });
  }

  Future<void> signOut() {
    return _run(() async {
      try {
        await _tokens.clear();
      } finally {
        await _clearLocalAccount();
        _signOutLocally();
      }
    });
  }

  Future<void> expireIfCurrent(String accessToken) {
    return _run(() async {
      final current = _session;
      if (current == null || current.accessToken != accessToken) return;

      try {
        await _tokens.clear();
      } finally {
        await _clearLocalAccount();
        _signOutLocally(expired: true);
      }
    });
  }

  Future<void> _clearTokensAfterExpiry() async {
    try {
      await _tokens.clear();
    } catch (_) {
      // The in-memory session is cleared regardless.
    }
  }

  Future<void> _clearTokensBestEffort() async {
    try {
      await _tokens.clear();
    } catch (_) {
      // Best effort: startup must not fail because secure storage is unhappy.
    }
  }

  Future<void> _clearLocalAccount() async {
    final callback = onSignedOut;
    if (callback == null) return;
    try {
      await callback();
    } catch (error) {
      debugPrint('Could not clear local account data: $error');
    }
  }

  void _signOutLocally({bool expired = false}) {
    _session = null;
    state.value = AuthState.signedOut(sessionExpired: expired);
  }

  Future<T> _run<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _pending = _pending.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }
}
