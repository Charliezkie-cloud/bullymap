import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/datasources/local/profile_dao.dart';
import 'package:bullymap/data/models/enums/user_role.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

class ProfileDataException implements Exception {
  const ProfileDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ProfileRepository {
  ProfileRepository(this._dao);

  final ProfileDao _dao;

  static ProfileRepository? _instance;
  static ProfileRepository get instance =>
      _instance ??= ProfileRepository(AppDatabase.instance.profileDao);

  Future<Profile?> getProfile() async {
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

  Future<Profile> saveProfile(Profile profile) async {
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
        throw const ProfileDataException(
          'That email is already used by another profile.',
        );
      }
      debugPrint('Profile save error: $error');
      throw const ProfileDataException(
        "Couldn't save your profile. Please try again.",
      );
    }

    return profile.copyWith(id: id);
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
