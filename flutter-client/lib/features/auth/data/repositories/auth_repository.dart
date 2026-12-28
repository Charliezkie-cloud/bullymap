import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/config/env.dart';
import 'package:bullymap/core/network/api_client.dart';
import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/features/auth/data/models/auth_login_result.dart';
import 'package:bullymap/features/auth/data/services/auth_api.dart';
import 'package:flutter/foundation.dart';

class AuthSignInException implements Exception {
  const AuthSignInException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthSignUpException implements Exception {
  const AuthSignUpException(this.message, {this.fieldErrors = const {}});

  final String message;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository({
    required AuthApi api,
    required ProfileRepository profiles,
    required AuthSession session,
    bool? isConfigured,
  }) : this._(
         api: api,
         profiles: profiles,
         session: session,
         isConfigured: isConfigured ?? Env.hasValidApiBaseUrl,
       );

  AuthRepository._({
    required this._api,
    required this._profiles,
    required this._session,
    required this._isConfigured,
  });

  static final AuthRepository instance = AuthRepository(
    api: AuthApi(ApiClient.instance.dio),
    profiles: ProfileRepository.instance,
    session: AuthSession.instance,
  );

  final AuthApi _api;
  final ProfileRepository _profiles;
  final AuthSession _session;
  final bool _isConfigured;

  Future<void> signIn({required String email, required String password}) async {
    if (!_isConfigured) {
      throw const AuthSignInException(
        'Sign-in is not configured for this build. Set API_BASE_URL first.',
      );
    }

    final AuthLoginResult result;
    try {
      result = await _api.login(email: email.trim(), password: password);
    } on ApiFailure catch (failure) {
      throw AuthSignInException(_messageForFailure(failure));
    }

    await _completeAuthentication(
      result,
      cacheErrorMessage:
          "Couldn't prepare your profile on this device. Please try again.",
      sessionErrorMessage:
          "Couldn't finish signing in on this device. Please try again.",
      buildFailure: (message) => AuthSignInException(message),
    );
  }

  Future<void> signUp({
    required String password,
    required String confirmPassword,
    required Profile profile,
  }) async {
    if (!_isConfigured) {
      throw const AuthSignUpException(
        'Sign-up is not configured for this build. Set API_BASE_URL first.',
      );
    }

    final AuthLoginResult result;
    try {
      result = await _api.register(
        password: password,
        confirmPassword: confirmPassword,
        profile: profile,
      );
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiFailureKind.emailInUse) {
        throw const AuthSignUpException(
          'An account with this email already exists.',
          fieldErrors: {'email': 'An account with this email already exists.'},
        );
      }
      throw AuthSignUpException(
        _messageForSignUpFailure(failure),
        fieldErrors: failure.fieldErrors,
      );
    }

    await _completeAuthentication(
      result,
      cacheErrorMessage:
          "Your account was created, but we couldn't prepare your profile on this device. Sign in to continue.",
      sessionErrorMessage:
          "Your account was created, but we couldn't save your session on this device. Sign in to continue.",
      buildFailure: (message) => AuthSignUpException(message),
    );
  }

  Future<void> _completeAuthentication(
    AuthLoginResult result, {
    required String cacheErrorMessage,
    required String sessionErrorMessage,
    required Exception Function(String message) buildFailure,
  }) async {
    final CachedProfileChange cached;
    try {
      cached = await _profiles.cacheAccountProfile(result.profile);
    } on ProfileDataException {
      throw buildFailure(cacheErrorMessage);
    }

    try {
      await _session.completeSignIn(result.session);
    } catch (_) {
      try {
        await _profiles.restoreCachedAccountProfile(cached);
      } catch (_) {
        debugPrint(
          'Could not restore the local profile cache after failed authentication.',
        );
      }
      throw buildFailure(sessionErrorMessage);
    }
  }

  static String _messageForFailure(ApiFailure failure) {
    return switch (failure.kind) {
      ApiFailureKind.unauthorized => 'Incorrect email or password.',
      ApiFailureKind.validation =>
        'Check your email and password and try again.',
      ApiFailureKind.rateLimited =>
        'Too many sign-in attempts. Wait a minute and try again.',
      ApiFailureKind.offline || ApiFailureKind.timeout =>
        "Couldn't reach Bully Map. Check your connection and try again.",
      ApiFailureKind.server || ApiFailureKind.badResponse =>
        "Couldn't sign in right now. Please try again.",
      _ => "Couldn't sign in. Please try again.",
    };
  }

  static String _messageForSignUpFailure(ApiFailure failure) {
    return switch (failure.kind) {
      ApiFailureKind.validation =>
        'Check your sign-up details and try again.',
      ApiFailureKind.rateLimited =>
        'Too many sign-up attempts. Wait a minute and try again.',
      ApiFailureKind.offline || ApiFailureKind.timeout =>
        "Couldn't reach Bully Map. Check your connection and try again.",
      ApiFailureKind.server || ApiFailureKind.badResponse =>
        "Couldn't create your account right now. Please try again.",
      _ => "Couldn't create your account. Please try again.",
    };
  }
}
