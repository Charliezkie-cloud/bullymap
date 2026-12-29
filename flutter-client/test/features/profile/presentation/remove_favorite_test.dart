import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/data/repositories/user_places_repository.dart';
import 'package:bullymap/features/profile/presentation/screens/places_screen.dart';
import 'package:bullymap/features/profile/presentation/screens/profile_screen.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late UserPlacesRepository places;
  late ProfileRepository profiles;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    places = UserPlacesRepository(db);
    profiles = ProfileRepository(db.profileDao);
  });

  tearDown(() => db.close());

  Future<void> seedPlaces() async {
    await profiles.saveProfile(
      Profile(
        firstName: 'Juan',
        lastName: 'Dela Cruz',
        email: 'juan@example.com',
      ),
    );
    await places.toggleFavorite(
      name: 'Mango Eatery',
      address: '123 Mango Avenue',
      latitude: 10.3157,
      longitude: 123.8854,
    );
    await places.recordVisit(
      name: 'Skeleton Market',
      latitude: 1,
      longitude: 1,
    );
  }

  Future<List<UserFavoriteRow>> activeFavorites() {
    return (db.select(
      db.userFavorites,
    )..where((favorite) => favorite.deletedAt.isNull())).get();
  }

  Future<void> useLargeSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  // Drift keeps a short-lived timer when a stream subscription is cancelled;
  // disposing the tree before the test ends lets that timer run.
  Future<void> disposeTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('places screen removes a favorite from local storage', (
    tester,
  ) async {
    await useLargeSurface(tester);
    await seedPlaces();

    await tester.pumpWidget(
      MaterialApp(home: PlacesScreen(repository: places)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mango Eatery'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.text('Mango Eatery'), findsNothing);
    expect(find.text('No favorite places yet.'), findsOneWidget);
    expect(find.text('Removed from favorites'), findsOneWidget);
    expect(await activeFavorites(), isEmpty);

    await disposeTree(tester);
  });

  testWidgets('profile card removes a favorite and keeps the history', (
    tester,
  ) async {
    await useLargeSurface(tester);
    await seedPlaces();

    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          title: 'Profile',
          repository: profiles,
          placesRepository: places,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mango Eatery'), findsOneWidget);
    // Only the favorite tile offers the remove action, not the history tile.
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.text('Mango Eatery'), findsNothing);
    expect(find.text('Skeleton Market'), findsOneWidget);
    expect(find.text('Removed from favorites'), findsOneWidget);
    expect(await activeFavorites(), isEmpty);

    await disposeTree(tester);
  });
}
