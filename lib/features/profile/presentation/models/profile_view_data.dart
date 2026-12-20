import 'package:bullymap/data/models/profile.dart';
import 'package:flutter/foundation.dart';

/// UI-only representation of the local profile.
@immutable
class ProfileViewData {
  const ProfileViewData({
    this.id,
    required this.firstName,
    required this.lastName,
    this.middleName,
    this.suffix,
    this.email,
    this.phone,
    this.birthDate,
    this.location,
  });

  factory ProfileViewData.fromProfile(Profile profile) {
    return ProfileViewData(
      id: profile.id,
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

  final String? id;
  final String firstName;
  final String? middleName;
  final String lastName;
  final String? suffix;
  final String? email;
  final String? phone;
  final DateTime? birthDate;
  final String? location;

  String get displayName => [
    _clean(firstName),
    _clean(middleName),
    _clean(lastName),
    _clean(suffix),
  ].whereType<String>().join(' ');

  String? get displayEmail => _clean(email);
  String? get displayPhone => _clean(phone);
  String? get displayLocation => _clean(location);
  String? get displayBirthDate =>
      birthDate == null ? null : formatDate(birthDate!);

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const _suffixes = {'jr', 'sr', 'ii', 'iii', 'iv', 'v'};

  static String formatDate(DateTime date) {
    return '${_months[date.month - 1]} ${date.day}, ${date.year}';
  }

  /// "Charles Henry M. Tinoy Jr." -> "CT". Empty name -> "?".
  String get initials {
    final words = displayName
        .split(RegExp(r'\s+'))
        .where(
          (word) =>
              word.isNotEmpty &&
              !_suffixes.contains(word.toLowerCase().replaceAll('.', '')),
        )
        .toList();
    if (words.isEmpty) return '?';
    final first = words.first[0];
    final last = words.length > 1 ? words.last[0] : '';
    return '$first$last'.toUpperCase();
  }

  Profile toProfile() {
    return Profile(
      id: id,
      firstName: _clean(firstName) ?? '',
      middleName: _clean(middleName),
      lastName: _clean(lastName) ?? '',
      suffix: _clean(suffix),
      email: _clean(email) ?? '',
      phone: _clean(phone),
      birthDate: birthDate,
      location: _clean(location),
    );
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  @override
  bool operator ==(Object other) {
    return other is ProfileViewData &&
        other.id == id &&
        listEquals(other._normalized, _normalized);
  }

  @override
  int get hashCode => Object.hash(id, Object.hashAll(_normalized));

  List<Object?> get _normalized => [
    _clean(firstName),
    _clean(middleName),
    _clean(lastName),
    _clean(suffix),
    _clean(email),
    _clean(phone),
    birthDate,
    _clean(location),
  ];
}

/// Visual states of the profile screen.
sealed class ProfileViewState {
  const ProfileViewState();
}

final class ProfileLoading extends ProfileViewState {
  const ProfileLoading();
}

final class ProfileEmpty extends ProfileViewState {
  const ProfileEmpty();
}

final class ProfileLoaded extends ProfileViewState {
  const ProfileLoaded(this.profile);

  final ProfileViewData profile;
}

final class ProfileError extends ProfileViewState {
  const ProfileError(this.message);

  final String message;
}
