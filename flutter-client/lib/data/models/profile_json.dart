import 'package:bullymap/data/models/profile.dart';

Profile profileFromAuthJson({
  required String userId,
  required String email,
  required Map<String, dynamic> json,
}) {
  return _profileFromJson(userId: userId, email: email, json: json);
}

Profile profileFromApiJson(Map<String, dynamic> json) {
  final userId = _requiredString(json, 'userPublicId', 'userPublicId');
  final email = _requiredString(json, 'email', 'email');
  return _profileFromJson(userId: userId, email: email, json: json);
}

Map<String, Object?> profileToUpdateJson(Profile profile) {
  return {
    'firstName': profile.firstName.trim(),
    'middleName': _optionalText(profile.middleName),
    'lastName': profile.lastName.trim(),
    'suffix': _optionalText(profile.suffix),
    'birthDate': _dateOnly(profile.birthDate),
    'phone': _optionalText(profile.phone),
    'location': _optionalText(profile.location),
    'email': profile.email.trim(),
  };
}

Profile _profileFromJson({
  required String userId,
  required String email,
  required Map<String, dynamic> json,
}) {
  return Profile(
    id: userId,
    firstName: _requiredString(json, 'firstName', 'firstName'),
    middleName: _optionalString(json, 'middleName'),
    lastName: _requiredString(json, 'lastName', 'lastName'),
    suffix: _optionalString(json, 'suffix'),
    email: email,
    phone: _optionalString(json, 'phone'),
    birthDate: _parseDateOnly(json['birthDate']),
    location: _optionalString(json, 'location'),
  );
}

String _requiredString(Map<String, dynamic> json, String key, String field) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Missing or invalid $field.');
  }
  return value;
}

String? _optionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) throw FormatException('Invalid $key.');
  return _optionalText(value);
}

DateTime? _parseDateOnly(Object? value) {
  if (value == null) return null;
  if (value is! String) throw const FormatException('Invalid birthDate.');
  final date = DateTime.tryParse(value);
  if (date == null) throw const FormatException('Invalid birthDate.');
  return DateTime(date.year, date.month, date.day);
}

String? _dateOnly(DateTime? date) {
  if (date == null) return null;
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String? _optionalText(String? value) {
  final trimmed = value?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}
