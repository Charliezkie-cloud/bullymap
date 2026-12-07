import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/datasources/local/profile_dao.dart';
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
      final row = await _dao.getLatest();
      return row?.toProfile();
    } catch (error) {
      debugPrint('Profile load error: $error');
      throw const ProfileDataException(
        "Couldn't load your profile. Please try again.",
      );
    }
  }

  Future<Profile> saveProfile(Profile profile) async {
    final id = profile.id ?? const Uuid().v7();
    final companion = ProfilesCompanion(
      id: Value(id),
      firstName: Value(profile.firstName.trim()),
      middleName: Value(_clean(profile.middleName)),
      lastName: Value(profile.lastName.trim()),
      suffix: Value(_clean(profile.suffix)),
      birthDate: Value(profile.birthDate),
      email: Value(profile.email.trim()),
      phone: Value(_clean(profile.phone)),
      location: Value(_clean(profile.location)),
      updatedAt: Value(DateTime.now()),
    );

    try {
      if (profile.id == null) {
        await _dao.insert(companion);
      } else {
        await _dao.updateById(id, companion);
      }
    } catch (error) {
      if ('$error'.contains('UNIQUE constraint failed: profiles.email')) {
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
  Profile toProfile() {
    return Profile(
      id: id,
      firstName: firstName,
      middleName: middleName,
      lastName: lastName,
      suffix: suffix,
      birthDate: birthDate,
      email: email,
      phone: phone,
      location: location,
    );
  }
}
