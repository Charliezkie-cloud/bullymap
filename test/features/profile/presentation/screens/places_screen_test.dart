import 'package:bullymap/core/services/place_pin_bridge.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/saved_place.dart';
import 'package:bullymap/data/repositories/saved_place_repository.dart';
import 'package:bullymap/features/profile/presentation/screens/places_screen.dart';
import 'package:bullymap/features/profile/presentation/widgets/places_pager.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakePlacesRepository extends SavedPlaceRepository {
  _FakePlacesRepository(
    AppDatabase database, {
    this.favorites = const [],
    this.history = const [],
  }) : super(database.profileDao, database.historyDao, database.favoriteDao);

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

class _FailingPlacesRepository extends SavedPlaceRepository {
  _FailingPlacesRepository(AppDatabase database)
    : super(database.profileDao, database.historyDao, database.favoriteDao);

  @override
  Stream<List<SavedPlace>> watchFavorites({int? limit = 5}) {
    return Stream.error(Exception('disk unavailable'));
  }

  @override
  Stream<List<SavedPlace>> watchHistory({int? limit = 5}) {
    return Stream.error(Exception('disk unavailable'));
  }
}

SavedPlace _place(String id, String name) {
  return SavedPlace(
    id: id,
    name: name,
    address: '123 Place Street',
    latitude: 10.3157,
    longitude: 123.8854,
    timestamp: DateTime(2026, 12, 8),
  );
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    PlacePinBridge.pending.value = null;
  });

  tearDown(() async {
    PlacePinBridge.pending.value = null;
    await db.close();
  });

  Future<void> useLargeSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  Future<void> pumpPlaces(
    WidgetTester tester, {
    List<SavedPlace> favorites = const [],
    List<SavedPlace> history = const [],
  }) async {
    await useLargeSurface(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: PlacesScreen(
          repository: _FakePlacesRepository(
            db,
            favorites: favorites,
            history: history,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows 15 favorites per page with pagers top and bottom', (
    tester,
  ) async {
    final favorites = List.generate(
      20,
      (index) => _place('favorite-$index', 'Place $index'),
    );

    await pumpPlaces(tester, favorites: favorites);

    expect(find.byType(PlacesPager), findsNWidgets(2));
    expect(find.text('Place 0'), findsOneWidget);
    expect(find.text('Place 14'), findsOneWidget);
    expect(find.text('Place 15'), findsNothing);

    await tester.tap(find.text('2').first);
    await tester.pumpAndSettle();

    expect(find.text('Place 15'), findsOneWidget);
    expect(find.text('Place 19'), findsOneWidget);
    expect(find.text('Place 0'), findsNothing);
  });

  testWidgets('shows an empty message for each tab', (tester) async {
    await pumpPlaces(tester);

    expect(find.text('No favorite places yet.'), findsOneWidget);

    await tester.tap(find.text('Recent history'));
    await tester.pumpAndSettle();

    expect(find.text('No recent places yet.'), findsOneWidget);
  });

  testWidgets('recent history tab lists history places', (tester) async {
    await pumpPlaces(tester, history: [_place('history-1', 'Skeleton Market')]);

    await tester.tap(find.text('Recent history'));
    await tester.pumpAndSettle();

    expect(find.text('Skeleton Market'), findsOneWidget);
  });

  testWidgets('tapping a place hands it to the home map', (tester) async {
    final favorites = [_place('favorite-1', 'Mango Eatery')];

    await useLargeSurface(tester);

    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Scaffold(
            body: shell,
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: shell.currentIndex,
              onTap: (index) => shell.goBranch(index),
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Home'),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            ),
          ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, state) =>
                      const Scaffold(body: Text('home')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (context, state) => Scaffold(
                    body: Builder(
                      builder: (context) => TextButton(
                        onPressed: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (context) => PlacesScreen(
                              repository: _FakePlacesRepository(
                                db,
                                favorites: favorites,
                              ),
                            ),
                          ),
                        ),
                        child: const Text('open'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mango Eatery'));
    await tester.pumpAndSettle();

    expect(PlacePinBridge.pending.value?.place.id, 'favorite-1');
    expect(find.text('home'), findsOneWidget);
    expect(find.text('open'), findsNothing);
  });

  testWidgets('shows an error with retry', (tester) async {
    await useLargeSurface(tester);

    await tester.pumpWidget(
      MaterialApp(home: PlacesScreen(repository: _FailingPlacesRepository(db))),
    );
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load your places."), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
