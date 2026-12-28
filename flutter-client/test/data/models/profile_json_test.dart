import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/models/profile_json.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps an auth profile and its user identity', () {
    final profile = profileFromAuthJson(
      userId: 'user-a',
      email: 'juan@example.com',
      json: {
        'firstName': 'Juan',
        'middleName': 'M.',
        'lastName': 'Dela Cruz',
        'suffix': 'Jr.',
        'birthDate': '1990-01-05',
        'phone': '+639171234567',
        'location': 'Cebu City',
      },
    );

    expect(profile.id, 'user-a');
    expect(profile.email, 'juan@example.com');
    expect(profile.birthDate, DateTime(1990, 1, 5));
    expect(profile.location, 'Cebu City');
  });

  test('maps a profile API response', () {
    final profile = profileFromApiJson({
      'userPublicId': 'user-a',
      'email': 'juan@example.com',
      'firstName': 'Juan',
      'middleName': null,
      'lastName': 'Dela Cruz',
      'suffix': null,
      'birthDate': null,
      'phone': null,
      'location': null,
    });

    expect(profile.id, 'user-a');
    expect(profile.middleName, isNull);
    expect(profile.birthDate, isNull);
  });

  test('sends optional blanks as null and a date-only birth date', () {
    final profile = const Profile(
      firstName: '  Juan ',
      middleName: ' ',
      lastName: 'Dela Cruz',
      suffix: '',
      email: ' juan@example.com ',
      phone: ' ',
      location: '',
      birthDate: null,
    ).copyWith(birthDate: DateTime(1990, 1, 5));

    final json = profileToUpdateJson(profile);

    expect(json['firstName'], 'Juan');
    expect(json['email'], 'juan@example.com');
    expect(json['middleName'], isNull);
    expect(json['suffix'], isNull);
    expect(json['phone'], isNull);
    expect(json['location'], isNull);
    expect(json['birthDate'], '1990-01-05');
    expect(json.containsKey('currentPassword'), isFalse);
  });

  test('rejects a profile without required names', () {
    expect(
      () => profileFromAuthJson(
        userId: 'user-a',
        email: 'juan@example.com',
        json: {'firstName': '', 'lastName': 'Dela Cruz'},
      ),
      throwsFormatException,
    );
  });
}
