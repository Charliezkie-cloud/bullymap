import 'dart:async';

import 'package:bullymap/core/theme/dark_theme.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/features/profile/presentation/screens/profile_screen.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_state_views.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _DelayedRepository extends ProfileRepository {
  _DelayedRepository(AppDatabase database) : super(database.profileDao);

  final completer = Completer<Profile?>();

  @override
  Future<Profile?> getProfile() => completer.future;
}

class _FlakyRepository extends ProfileRepository {
  _FlakyRepository(AppDatabase database) : super(database.profileDao);

  int loads = 0;

  @override
  Future<Profile?> getProfile() async {
    loads++;
    if (loads == 1) {
      throw const ProfileDataException('Database unavailable');
    }
    return null;
  }
}

void main() {
  late AppDatabase db;
  late ProfileRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = ProfileRepository(db.profileDao);
  });

  tearDown(() => db.close());

  Future<void> pumpProfile(
    WidgetTester tester, {
    ProfileRepository? overrideRepository,
    ThemeData? theme,
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: ProfileScreen(
          title: 'Profile',
          repository: overrideRepository ?? repository,
        ),
      ),
    );
  }

  Future<Profile> seedProfile() {
    return repository.saveProfile(
      Profile(
        firstName: 'Juan',
        middleName: 'M.',
        lastName: 'Dela Cruz',
        suffix: 'Jr.',
        email: 'juan@example.com',
        phone: '09171234567',
        birthDate: DateTime(1990, 1, 5),
        location: 'Cebu City',
      ),
    );
  }

  testWidgets('loading skeleton exposes a semantics label', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileHeaderSkeleton()));

    expect(find.bySemanticsLabel('Loading profile'), findsOneWidget);
  });

  testWidgets('shows the empty state when no profile is stored', (
    tester,
  ) async {
    await pumpProfile(tester);
    await tester.pumpAndSettle();

    expect(find.text('No profile yet'), findsOneWidget);
    expect(find.text('Set up profile'), findsOneWidget);
  });

  testWidgets('shows the skeleton while loading', (tester) async {
    final delayed = _DelayedRepository(db);
    await pumpProfile(tester, overrideRepository: delayed);

    expect(find.byType(ProfileHeaderSkeleton), findsOneWidget);

    delayed.completer.complete(null);
    await tester.pumpAndSettle();

    expect(find.text('No profile yet'), findsOneWidget);
  });

  testWidgets('renders the stored profile with its details', (tester) async {
    await seedProfile();
    await pumpProfile(tester);
    await tester.pumpAndSettle();

    expect(find.text('Juan M. Dela Cruz Jr.'), findsOneWidget);
    expect(find.text('JC'), findsOneWidget);
    expect(find.text('juan@example.com'), findsOneWidget);
    expect(find.text('Details'), findsOneWidget);
    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('09171234567'), findsOneWidget);
    expect(find.text('Jan 5, 1990'), findsOneWidget);
    expect(find.text('Cebu City'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
  });

  testWidgets('hides the details card when optional fields are empty', (
    tester,
  ) async {
    await repository.saveProfile(
      const Profile(
        firstName: 'Juan',
        lastName: 'Dela Cruz',
        email: 'juan@example.com',
      ),
    );
    await pumpProfile(tester);
    await tester.pumpAndSettle();

    expect(find.text('Juan Dela Cruz'), findsOneWidget);
    expect(find.text('Details'), findsNothing);
    expect(find.byIcon(Icons.phone_outlined), findsNothing);
  });

  testWidgets('set up profile saves a new row and shows the card', (
    tester,
  ) async {
    await pumpProfile(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Set up profile'));
    await tester.pumpAndSettle();
    expect(find.text('Create profile'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      'Juan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Last name'),
      'Dela Cruz',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'juan@example.com',
    );
    await tester.pump();

    await tester.tap(find.text('Create profile'));
    await tester.pumpAndSettle();

    expect(find.text('Juan Dela Cruz'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);

    final row = await db.select(db.profiles).getSingle();
    expect(row.firstName, 'Juan');
    expect(row.email, 'juan@example.com');
  });

  testWidgets('editing the profile updates the card and the row', (
    tester,
  ) async {
    await seedProfile();
    await pumpProfile(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Edit profile'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Location'),
      'Manila',
    );
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Manila'), findsOneWidget);
    expect(find.text('Cebu City'), findsNothing);

    final row = await db.select(db.profiles).getSingle();
    expect(row.location, 'Manila');
  });

  testWidgets('shows an error state and retries', (tester) async {
    final flaky = _FlakyRepository(db);
    await pumpProfile(tester, overrideRepository: flaky);
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load your profile"), findsOneWidget);
    expect(find.text('Database unavailable'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('No profile yet'), findsOneWidget);
    expect(flaky.loads, 2);
  });

  testWidgets('renders in dark mode', (tester) async {
    await seedProfile();
    await pumpProfile(tester, theme: DarkTheme.theme);
    await tester.pumpAndSettle();

    expect(find.text('Juan M. Dela Cruz Jr.'), findsOneWidget);
    expect(find.text('Details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long values do not overflow at a 1.3 text scale', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await repository.saveProfile(
      Profile(
        firstName: 'A' * 60,
        lastName: 'B' * 60,
        email: '${'c' * 120}@example.com',
        location: 'D' * 200,
      ),
    );
    await pumpProfile(tester);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
