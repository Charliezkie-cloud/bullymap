import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/features/profile/presentation/models/profile_view_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProfileViewData', () {
    test('initials skip middle names and suffixes', () {
      expect(
        const ProfileViewData(
          firstName: 'Charles',
          middleName: 'Henry M.',
          lastName: 'Tinoy',
          suffix: 'Jr.',
        ).initials,
        'CT',
      );
    });

    test('initials skip the V suffix', () {
      expect(
        const ProfileViewData(
          firstName: 'Charles',
          lastName: 'Tinoy',
          suffix: 'V',
        ).initials,
        'CT',
      );
    });

    test('uses a single initial for a one-word name', () {
      expect(
        const ProfileViewData(firstName: 'juan', lastName: '').initials,
        'J',
      );
    });

    test('returns a fallback initial for an empty name', () {
      expect(
        const ProfileViewData(firstName: '   ', lastName: '').initials,
        '?',
      );
    });

    test('joins the name parts and skips blanks', () {
      expect(
        const ProfileViewData(
          firstName: 'Juan',
          middleName: 'M.',
          lastName: 'Dela Cruz',
          suffix: 'Jr.',
        ).displayName,
        'Juan M. Dela Cruz Jr.',
      );
      expect(
        const ProfileViewData(
          firstName: 'Juan',
          lastName: 'Dela Cruz',
        ).displayName,
        'Juan Dela Cruz',
      );
    });

    test('treats blank optional fields as absent', () {
      expect(
        const ProfileViewData(firstName: 'A', lastName: 'B', email: '  '),
        const ProfileViewData(firstName: 'A', lastName: 'B'),
      );
    });

    test('formats the birth date', () {
      const data = ProfileViewData(
        firstName: 'A',
        lastName: 'B',
        birthDate: null,
      );
      expect(data.displayBirthDate, isNull);
      expect(
        ProfileViewData(
          firstName: 'A',
          lastName: 'B',
          birthDate: DateTime(1990, 1, 5),
        ).displayBirthDate,
        'Jan 5, 1990',
      );
    });

    test('round-trips through the domain model', () {
      final profile = Profile(
        id: 'id-1',
        firstName: 'Juan',
        middleName: 'M.',
        lastName: 'Dela Cruz',
        suffix: 'Jr.',
        email: 'juan@example.com',
        phone: '09171234567',
        birthDate: DateTime(1990, 1, 5),
        location: 'Cebu City',
      );

      final data = ProfileViewData.fromProfile(profile);

      expect(data.id, 'id-1');
      expect(data.displayName, 'Juan M. Dela Cruz Jr.');
      expect(data.toProfile().id, 'id-1');
      expect(data.toProfile().email, 'juan@example.com');
    });
  });
}
