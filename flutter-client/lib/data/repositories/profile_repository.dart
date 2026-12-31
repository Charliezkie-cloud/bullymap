import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/api_client.dart';
import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/datasources/local/profile_dao.dart';
import 'package:bullymap/data/models/enums/user_role.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/features/profile/data/services/profile_api.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

class CachedProfileChange {
  const CachedProfileChange({required this.previous, required this.cached});

  final Profile? previous;
  final Profile cached;
}

class ProfileDataException implements Exception {
  const ProfileDataException(this.message, {this.fieldErrors = const {}});

  final String message;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

class ProfileRepository {
  ProfileRepository(
    ProfileDao dao, {
    ProfileApi? profileApi,
    AuthSession? authSession,
  }) : this._(dao, profileApi: profileApi, authSession: authSession);

  ProfileRepository._(
    this._dao, {
    this._profileApi,
    this._authSession,
  });

  final ProfileDao _dao;
  final ProfileApi? _profileApi;
  final AuthSession? _authSession;

  static final ProfileRepository instance = ProfileRepository(
    AppDatabase.instance.profileDao,
    profileApi: ProfileApi(ApiClient.instance.dio),
    authSession: AuthSession.instance,
  );

  Future<Profile?> getProfile() {
    if (_hasAccountSession) return _getAccountProfile();
    return _getLocalProfile();
  }

  Future<Profile> saveProfile(Profile profile) {
    if (_hasAccountSession) return _saveAccountProfile(profile);
    return _saveLocalProfile(profile);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final session = _authSession;
    final current = session?.currentSession;
    if (session == null || !session.isSignedIn || current == null) {
      throw const ProfileDataException('Sign in to change your password.');
    }
    final api = _profileApi;
    if (api == null) {
      throw const ProfileDataException(
        "Couldn't update your password. Please try again.",
      );
    }

    try {
      await api.changePassword(
        current.userId,
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      _ensureSessionStillMatches(current.userId);
    } on ApiFailure catch (failure) {
      throw _passwordFailureFor(failure);
    }
  }

  Future<void> clearLocalAccountData() async {
    final db = _dao.attachedDatabase;
    await db.transaction(() async {
      await db.delete(db.userPlaceSyncEntries).go();
      await db.delete(db.placeSubmissions).go();
      await db.delete(db.userFavorites).go();
      await db.delete(db.userHistories).go();
      await (db.delete(
        db.places,
      )..where((place) => place.ownerUserId.isNotNull())).go();
      await db.delete(db.profiles).go();
      await db.delete(db.users).go();
    });
  }

  Future<CachedProfileChange> cacheAccountProfile(Profile profile) async {
    final previous = await _getLocalProfile();
    final cached = await _saveLocalProfile(
      previous == null ? _withoutId(profile) : profile.copyWith(id: previous.id),
    );
    return CachedProfileChange(previous: previous, cached: cached);
  }

  Future<void> restoreCachedAccountProfile(CachedProfileChange change) async {
    final previous = change.previous;
    if (previous != null) {
      await _saveLocalProfile(previous);
      return;
    }

    final cachedId = change.cached.id;
    if (cachedId != null) {
      await _dao.deleteProfile(cachedId);
    }
  }

  bool get _hasAccountSession {
    final session = _authSession;
    return session != null &&
        session.isSignedIn &&
        session.currentSession != null;
  }

  Future<Profile?> _getAccountProfile() async {
    final session = _authSession!;
    final current = session.currentSession!;
    final api = _profileApi;
    if (api == null) {
      throw const ProfileDataException(
        "Couldn't load your profile. Please try again.",
      );
    }

    try {
      final remote = await api.fetchProfile(current.userId);
      _ensureSessionStillMatches(current.userId);
      await _cacheProfileBestEffort(remote);
      return remote;
    } on ApiFailure catch (failure) {
      if (_canReadCache(failure.kind)) {
        _ensureSessionStillMatches(current.userId);
        final cached = await _getLocalProfile();
        if (cached != null) return cached;
      }
      throw _failureFor(failure, loading: true);
    }
  }

  Future<Profile> _saveAccountProfile(Profile profile) async {
    final session = _authSession!;
    final current = session.currentSession!;
    final api = _profileApi;
    if (api == null) {
      throw const ProfileDataException(
        "Couldn't save your profile. Please try again.",
      );
    }

    try {
      final remote = await api.updateProfile(current.userId, profile);
      _ensureSessionStillMatches(current.userId);
      await _cacheProfileBestEffort(remote);
      return remote;
    } on ApiFailure catch (failure) {
      throw _failureFor(failure, loading: false);
    }
  }

  void _ensureSessionStillMatches(String userId) {
    final session = _authSession;
    if (session == null ||
        !session.isSignedIn ||
        session.currentSession?.userId != userId) {
      throw const ProfileDataException(
        'Your account session changed. Sign in and try again.',
      );
    }
  }

  Future<void> _cacheProfileBestEffort(Profile remote) async {
    try {
      final previous = await _getLocalProfile();
      await _saveLocalProfile(
        previous == null
            ? _withoutId(remote)
            : remote.copyWith(id: previous.id),
      );
    } catch (_) {
      // The API response is authoritative; a failed cache write must not turn
      // a successful read or save into a failure.
      debugPrint('Could not refresh the cached profile.');
    }
  }

  Future<Profile?> _getLocalProfile() async {
    try {
      final latest = await _dao.getLatest();
      if (latest == null) return null;
      return latest.profile.toProfile(latest.user);
    } catch (error) {
      debugPrint('Profile load error: $error');
      throw const ProfileDataException(
        "Couldn't load your profile. Please try again.",
      );
    }
  }

  Future<Profile> _saveLocalProfile(Profile profile) async {
    final id = profile.id ?? const Uuid().v7();
    final now = DateTime.now().toUtc();
    final email = profile.email.trim();

    final profileValues = ProfilesCompanion(
      userId: Value(id),
      firstName: Value(profile.firstName.trim()),
      middleName: Value(_clean(profile.middleName)),
      lastName: Value(profile.lastName.trim()),
      suffix: Value(_clean(profile.suffix)),
      birthDate: Value(profile.birthDate),
      phone: Value(_clean(profile.phone)),
      location: Value(_clean(profile.location)),
      updatedAt: Value(now),
    );

    try {
      if (profile.id == null) {
        await _dao.insertProfile(
          user: UsersCompanion.insert(
            id: Value(id),
            email: email,
            role: UserRole.member,
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
          profile: ProfilesCompanion.insert(
            userId: id,
            firstName: profile.firstName.trim(),
            middleName: Value(_clean(profile.middleName)),
            lastName: profile.lastName.trim(),
            suffix: Value(_clean(profile.suffix)),
            birthDate: Value(profile.birthDate),
            phone: Value(_clean(profile.phone)),
            location: Value(_clean(profile.location)),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      } else {
        await _dao.updateProfile(
          userId: id,
          user: UsersCompanion(email: Value(email), updatedAt: Value(now)),
          profile: profileValues,
        );
      }
    } catch (error) {
      final message = '$error'.toLowerCase();
      if (message.contains('unique constraint failed') &&
          message.contains('email')) {
        const emailMessage = 'That email is already used by another profile.';
        throw const ProfileDataException(
          emailMessage,
          fieldErrors: {'email': emailMessage},
        );
      }
      debugPrint('Profile save error: $error');
      throw const ProfileDataException(
        "Couldn't save your profile. Please try again.",
      );
    }

    return profile.copyWith(id: id);
  }

  static bool _canReadCache(ApiFailureKind kind) {
    return switch (kind) {
      ApiFailureKind.offline ||
      ApiFailureKind.timeout ||
      ApiFailureKind.server => true,
      _ => false,
    };
  }

  static ProfileDataException _passwordFailureFor(ApiFailure failure) {
    return switch (failure.kind) {
      ApiFailureKind.offline ||
      ApiFailureKind.timeout => const ProfileDataException(
        "Couldn't update your password. Check your connection and try again.",
      ),
      ApiFailureKind.unauthorized => const ProfileDataException(
        'Your session expired. Sign in again.',
      ),
      ApiFailureKind.forbidden => const ProfileDataException(
        "You don't have permission to change this password.",
      ),
      ApiFailureKind.notFound => const ProfileDataException(
        "Your account couldn't be found. Please sign in again.",
      ),
      ApiFailureKind.validation => ProfileDataException(
        'Check the highlighted password fields.',
        fieldErrors: failure.fieldErrors,
      ),
      ApiFailureKind.conflict => const ProfileDataException(
        'Your account changed on another device. Try again.',
      ),
      ApiFailureKind.rateLimited => const ProfileDataException(
        'Too many requests. Wait a moment and try again.',
      ),
      ApiFailureKind.emailInUse ||
      ApiFailureKind.server ||
      ApiFailureKind.badResponse => const ProfileDataException(
        "Couldn't update your password right now. Please try again.",
      ),
    };
  }

  static ProfileDataException _failureFor(
    ApiFailure failure, {
    required bool loading,
  }) {
    return switch (failure.kind) {
      ApiFailureKind.offline ||
      ApiFailureKind.timeout => ProfileDataException(
        loading
            ? "Couldn't load your profile. Check your connection and try again."
            : "Couldn't save your profile. Check your connection and try again.",
      ),
      ApiFailureKind.unauthorized => const ProfileDataException(
        'Your session expired. Sign in again.',
      ),
      ApiFailureKind.forbidden => ProfileDataException(
        loading
            ? "You don't have permission to view this profile."
            : "You don't have permission to update this profile.",
      ),
      ApiFailureKind.notFound => const ProfileDataException(
        "Your profile couldn't be found. Please sign in again.",
      ),
      ApiFailureKind.validation => ProfileDataException(
        'Check the highlighted profile fields.',
        fieldErrors: failure.fieldErrors,
      ),
      ApiFailureKind.emailInUse => const ProfileDataException(
        'That email is already used by another account.',
        fieldErrors: {'email': 'That email is already used by another account.'},
      ),
      ApiFailureKind.conflict => const ProfileDataException(
        'Your profile changed on another device. Reload it and try again.',
      ),
      ApiFailureKind.rateLimited => const ProfileDataException(
        'Too many requests. Wait a moment and try again.',
      ),
      ApiFailureKind.server ||
      ApiFailureKind.badResponse => ProfileDataException(
        loading
            ? "Couldn't load your profile right now. Please try again."
            : "Couldn't save your profile right now. Please try again.",
      ),
    };
  }

  static Profile _withoutId(Profile profile) {
    return Profile(
      firstName: profile.firstName,
      middleName: profile.middleName,
      lastName: profile.lastName,
      suffix: profile.suffix,
      email: profile.email,
      phone: profile.phone,
      birthDate: profile.birthDate,
      location: profile.location,
    );
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

extension ProfileRowMapper on ProfileRow {
  Profile toProfile(UserRow user) {
    return Profile(
      id: userId,
      firstName: firstName,
      middleName: middleName,
      lastName: lastName,
      suffix: suffix,
      birthDate: birthDate,
      email: user.email,
      phone: phone,
      location: location,
    );
  }
}
