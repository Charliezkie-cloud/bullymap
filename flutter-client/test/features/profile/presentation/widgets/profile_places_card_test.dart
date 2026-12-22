import 'package:bullymap/core/theme/dark_theme.dart';
import 'package:bullymap/data/models/saved_place.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_places_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  SavedPlace place(
    String id,
    String name, {
    String? address,
    DateTime? timestamp,
  }) {
    return SavedPlace(
      id: id,
      name: name,
      address: address,
      latitude: 10.3157,
      longitude: 123.8854,
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  Widget wrap(Widget child, {ThemeData? theme}) {
    return MaterialApp(
      theme: theme,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );
  }

  testWidgets('renders favorites and history sections', (tester) async {
    await tester.pumpWidget(
      wrap(
        ProfilePlacesCard(
          favorites: [
            place('favorite-1', 'Mango Eatery', address: 'Mango Ave'),
          ],
          history: [
            place('history-1', 'Skeleton Market', address: '8 Skeleton Road'),
          ],
        ),
      ),
    );

    expect(find.text('Places'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Recent history'), findsOneWidget);
    expect(find.text('Mango Eatery'), findsOneWidget);
    expect(find.text('Skeleton Market'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('shows both empty messages when there are no places', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const ProfilePlacesCard()));

    expect(find.text('No favorite places yet.'), findsOneWidget);
    expect(find.text('No recent places yet.'), findsOneWidget);
  });

  testWidgets('shows an error with a retry action', (tester) async {
    var retried = false;

    await tester.pumpWidget(
      wrap(
        ProfilePlacesCard(
          errorMessage: 'Database unavailable',
          onRetry: () => retried = true,
        ),
      ),
    );

    expect(find.text('Database unavailable'), findsOneWidget);
    await tester.tap(find.text('Try again'));

    expect(retried, isTrue);
  });

  testWidgets('renders in dark mode', (tester) async {
    await tester.pumpWidget(
      wrap(
        ProfilePlacesCard(
          favorites: [place('favorite-1', 'Mango Eatery')],
          history: [place('history-1', 'Skeleton Market')],
        ),
        theme: DarkTheme.theme,
      ),
    );

    expect(find.text('Mango Eatery'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long values do not overflow at a 1.3 text scale', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      wrap(
        ProfilePlacesCard(
          favorites: [place('favorite-1', 'A' * 120, address: 'B' * 200)],
          history: [place('history-1', 'C' * 120, address: 'D' * 200)],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('skeleton mirrors the populated card', (tester) async {
    await tester.pumpWidget(wrap(const ProfilePlacesCardSkeleton()));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(ProfilePlacesCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a place reports it', (tester) async {
    SavedPlace? tapped;

    await tester.pumpWidget(
      wrap(
        ProfilePlacesCard(
          favorites: [place('favorite-1', 'Mango Eatery')],
          onPlaceTap: (value) => tapped = value,
        ),
      ),
    );

    await tester.tap(find.text('Mango Eatery'));

    expect(tapped?.id, 'favorite-1');
  });

  testWidgets('view all triggers the callback', (tester) async {
    var viewed = false;

    await tester.pumpWidget(
      wrap(
        ProfilePlacesCard(
          history: [place('history-1', 'Skeleton Market')],
          onViewAll: () => viewed = true,
        ),
      ),
    );

    await tester.tap(find.text('View all'));

    expect(viewed, isTrue);
  });

  testWidgets('hides view all when there are no places', (tester) async {
    await tester.pumpWidget(wrap(ProfilePlacesCard(onViewAll: () {})));

    expect(find.text('View all'), findsNothing);
  });
}
