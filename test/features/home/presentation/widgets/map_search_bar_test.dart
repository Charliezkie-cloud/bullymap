import 'package:bullymap/features/home/data/models/location_suggestion.dart';
import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/widgets/map_category_chips.dart';
import 'package:bullymap/features/home/presentation/widgets/map_search_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _school = PinnedLocation(
  name: 'Cebu Academy',
  address: '123 Mango Ave',
  latitude: 10.3157,
  longitude: 123.8854,
);

void main() {
  group('MapSearchBar.matchCategory', () {
    test('matches every default category label', () {
      for (final category in MapCategoryChips.defaultCategories) {
        expect(
          MapSearchBar.matchCategory(category.label)?.label,
          category.label,
        );
      }
    });

    test('ignores case and extra whitespace', () {
      expect(MapSearchBar.matchCategory('  SCHOOL  ')?.label, 'School');
      expect(MapSearchBar.matchCategory('gas  station')?.label, 'Gas Stations');
    });

    test('matches singular and plural forms', () {
      expect(MapSearchBar.matchCategory('schools')?.label, 'School');
      expect(MapSearchBar.matchCategory('restaurant')?.label, 'Restaurants');
      expect(MapSearchBar.matchCategory('hotel')?.label, 'Hotels');
      expect(MapSearchBar.matchCategory('bar')?.label, 'Bar');
      expect(MapSearchBar.matchCategory('bars')?.label, 'Bar');
      expect(MapSearchBar.matchCategory('salons')?.label, 'Salon');
      expect(MapSearchBar.matchCategory('markets')?.label, 'Market');
      expect(MapSearchBar.matchCategory('malls')?.label, 'Mall');
      expect(MapSearchBar.matchCategory('stores')?.label, 'Store');
      expect(MapSearchBar.matchCategory('gas station')?.label, 'Gas Stations');
      expect(MapSearchBar.matchCategory('gas stations')?.label, 'Gas Stations');
      expect(MapSearchBar.matchCategory('parking')?.label, 'Parking');
    });

    test('understands locator phrases and search intent', () {
      expect(MapSearchBar.matchCategory('School near me')?.label, 'School');
      expect(
        MapSearchBar.matchCategory('Restaurant near me')?.label,
        'Restaurants',
      );
      expect(MapSearchBar.matchCategory('schools nearby')?.label, 'School');
      expect(MapSearchBar.matchCategory('nearest hotel')?.label, 'Hotels');
      expect(MapSearchBar.matchCategory('show me bars near me')?.label, 'Bar');
      expect(
        MapSearchBar.matchCategory('gas station near me')?.label,
        'Gas Stations',
      );
      expect(
        MapSearchBar.matchCategory('find a school near here')?.label,
        'School',
      );
    });

    test('rejects qualifiers and partial words', () {
      expect(MapSearchBar.matchCategory(''), isNull);
      expect(MapSearchBar.matchCategory('sch'), isNull);
      expect(MapSearchBar.matchCategory('school bus'), isNull);
      expect(MapSearchBar.matchCategory('school near cebu'), isNull);
      expect(MapSearchBar.matchCategory('school supplies'), isNull);
      expect(MapSearchBar.matchCategory('mall of asia'), isNull);
      expect(MapSearchBar.matchCategory('coffee'), isNull);
      expect(MapSearchBar.matchCategory('gas'), isNull);
    });
  });

  group('MapSearchBar category autocomplete', () {
    testWidgets('fills the list for a near-me query and selects locally', (
      WidgetTester tester,
    ) async {
      MapCategory? selectedCategory;
      PinnedLocation? selectedPlace;
      List<LocationSuggestion>? remoteResults;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MapSearchBar(
              onSuggestionSelected: (_) {},
              onSearchResults: (results) => remoteResults = results,
              onSearchFocusChanged: (_) {},
              onCategorySearchSubmitted: (_) {},
              onLocalSuggestionSelected: (category, place) {
                selectedCategory = category;
                selectedPlace = place;
              },
              loadCategoryPlaces: (category) async =>
                  category == 'School' ? const [_school] : const [],
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'schools near me');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text(_school.name), findsOneWidget);
      expect(remoteResults, isNull);

      await tester.tap(find.text(_school.name));
      await tester.pumpAndSettle();

      expect(selectedCategory?.label, 'School');
      expect(selectedPlace?.name, _school.name);
      expect(find.text(_school.name), findsOneWidget);
    });

    testWidgets(
      'submitting a near-me category query opens the category sheet',
      (WidgetTester tester) async {
        MapCategory? submittedCategory;
        List<LocationSuggestion>? remoteResults;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MapSearchBar(
                onSuggestionSelected: (_) {},
                onSearchResults: (results) => remoteResults = results,
                onSearchFocusChanged: (_) {},
                onCategorySearchSubmitted: (category) =>
                    submittedCategory = category,
                onLocalSuggestionSelected: (_, _) {},
                loadCategoryPlaces: (category) async =>
                    category == 'School' ? const [_school] : const [],
              ),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'School near me');
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(submittedCategory?.label, 'School');
        expect(remoteResults, isNull);
      },
    );
  });
}
