import 'package:bullymap/features/home/data/models/location_suggestion.dart';
import 'package:bullymap/features/home/presentation/widgets/map_search_result_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _adKey = Key('search-ad');

void main() {
  late ScrollController controller;

  setUp(() {
    controller = ScrollController();
  });

  tearDown(() {
    controller.dispose();
  });

  Widget buildSheet({
    required List<LocationSuggestion> suggestions,
    bool isLoading = false,
    Widget? ad,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: MapSearchResultSheet(
          suggestions: suggestions,
          isLoading: isLoading,
          scrollController: controller,
          onClose: () {},
          onSelected: (_) {},
          ad: ad,
        ),
      ),
    );
  }

  Future<void> useTallSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  const suggestions = [
    LocationSuggestion(
      mapboxId: 'first',
      name: 'First Place',
      placeFormatted: 'First Street',
    ),
    LocationSuggestion(
      mapboxId: 'second',
      name: 'Second Place',
      placeFormatted: 'Second Street',
    ),
  ];

  testWidgets('shows the ad after the last search result', (tester) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      buildSheet(
        suggestions: suggestions,
        ad: const SizedBox(key: _adKey, height: 60),
      ),
    );

    expect(find.byKey(_adKey), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(_adKey)).dy,
      greaterThan(tester.getTopLeft(find.text('Second Place')).dy),
    );
  });

  testWidgets('hides the ad while search results are loading', (tester) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      buildSheet(
        suggestions: suggestions,
        isLoading: true,
        ad: const SizedBox(key: _adKey, height: 60),
      ),
    );

    expect(find.byKey(_adKey), findsNothing);
  });

  testWidgets('hides the ad when there are no search results', (tester) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      buildSheet(
        suggestions: const [],
        ad: const SizedBox(key: _adKey, height: 60),
      ),
    );

    expect(find.text('No results found'), findsOneWidget);
    expect(find.byKey(_adKey), findsNothing);
  });
}
