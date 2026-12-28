import 'dart:async';

import 'package:bullymap/app/routes.dart';
import 'package:bullymap/core/services/place_pin_bridge.dart';
import 'package:bullymap/core/theme/dark_theme.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/models/saved_place.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/data/repositories/saved_place_repository.dart';
import 'package:bullymap/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:bullymap/features/profile/presentation/screens/profile_screen.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_state_views.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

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

class _FakePlacesRepository extends SavedPlaceRepository {
  _FakePlacesRepository(
    super.database, {
    this.favorites = const [],
    this.history = const [],
  });

  final List<SavedPlace> favorites;
  final List<SavedPlace> history;

  @override
  Stream<List<SavedPlace>> watchFavorites({int? limit = 5}) {
    return Stream.value(favorites);
  }

  @override
  Stream<List<SavedPlace>> watchHistory({int? limit = 5}) {
    return Stream.value(history);
  }
}

void main() {
  late AppDatabase db;
  late ProfileRepository repository;
  late SavedPlaceRepository placesRepository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = ProfileRepository(db.profileDao);
    placesRepository = _FakePlacesRepository(db);
  });

  tearDown(() => db.close());

  Future<void> pumpProfile(
    WidgetTester tester, {
    ProfileRepository? overrideRepository,
    SavedPlaceRepository? overridePlacesRepository,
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
          placesRepository: overridePlacesRepository ?? placesRepository,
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

  testWidgets('hides the places card and explains why until setup', (
    tester,
  ) async {
    await pumpProfile(tester);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Create an account to set up your profile and unlock location history and favorites.',
      ),
      findsOneWidget,
    );
    expect(find.text('Places'), findsNothing);
    expect(find.text('Favorites'), findsNothing);
  });

  testWidgets('hides the places card while the profile is loading', (
    tester,
  ) async {
    final delayed = _DelayedRepository(db);
    await pumpProfile(tester, overrideRepository: delayed);

    expect(find.byType(ProfileHeaderSkeleton), findsOneWidget);
    expect(find.text('Places'), findsNothing);

    delayed.completer.complete(null);
    await tester.pumpAndSettle();

    expect(find.text('No profile yet'), findsOneWidget);
  });

  testWidgets('hides the places card when the profile fails to load', (
    tester,
  ) async {
    final flaky = _FlakyRepository(db);
    await pumpProfile(tester, overrideRepository: flaky);
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load your profile"), findsOneWidget);
    expect(find.text('Places'), findsNothing);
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

  testWidgets('shows favorites and history for a stored profile', (
    tester,
  ) async {
    await seedProfile();

    final places = _FakePlacesRepository(
      db,
      favorites: [
        SavedPlace(
          id: 'favorite-1',
          name: 'Mango Eatery',
          address: '123 Mango Avenue',
          latitude: 10.3157,
          longitude: 123.8854,
          timestamp: DateTime(2026, 12, 8),
        ),
      ],
      history: [
        SavedPlace(
          id: 'history-1',
          name: 'Skeleton Market',
          address: '8 Skeleton Road',
          latitude: 10.3200,
          longitude: 123.8900,
          timestamp: DateTime(2026, 12, 8),
        ),
      ],
    );

    await pumpProfile(tester, overridePlacesRepository: places);
    await tester.pumpAndSettle();

    expect(find.text('Places'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Recent history'), findsOneWidget);
    expect(find.text('Mango Eatery'), findsOneWidget);
    expect(find.text('Skeleton Market'), findsOneWidget);
  });

  testWidgets('tapping a place opens home with that place pending', (
    tester,
  ) async {
    await seedProfile();

    final places = _FakePlacesRepository(
      db,
      favorites: [
        SavedPlace(
          id: 'favorite-1',
          name: 'Mango Eatery',
          address: '123 Mango Avenue',
          latitude: 10.3157,
          longitude: 123.8854,
          timestamp: DateTime(2026, 12, 8),
        ),
      ],
    );

    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: '/profile',
          builder: (context, state) => ProfileScreen(
            title: 'Profile',
            repository: repository,
            placesRepository: places,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(() => PlacePinBridge.pending.value = null);

    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mango Eatery'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(PlacePinBridge.pending.value?.place.id, 'favorite-1');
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

  testWidgets('set up profile opens the sign-up flow without a local row', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: Routes.profile,
      routes: [
        GoRoute(
          path: Routes.profile,
          builder: (context, state) => ProfileScreen(
            title: 'Profile',
            repository: repository,
            placesRepository: placesRepository,
          ),
        ),
        GoRoute(
          path: Routes.signUp,
          builder: (context, state) => SignUpScreen(
            onSignUp:
                ({
                  required password,
                  required confirmPassword,
                  required profile,
                }) async {},
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Set up profile'));
    await tester.pumpAndSettle();

    expect(find.text('Sign up'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(await db.select(db.profiles).get(), isEmpty);
    expect(await db.select(db.users).get(), isEmpty);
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
