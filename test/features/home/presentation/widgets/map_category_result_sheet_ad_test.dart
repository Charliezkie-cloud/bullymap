import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/widgets/map_category_result_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _adKey = Key('category-ad');

void main() {
  late ScrollController controller;

  setUp(() {
    controller = ScrollController();
  });

  tearDown(() {
    controller.dispose();
  });

  Widget buildSheet({
    required List<PinnedLocation> locations,
    bool isLoading = false,
    String? errorMessage,
    Widget? ad,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: MapCategoryResultSheet(
          title: 'Restaurants',
          locations: locations,
          isLoading: isLoading,
          errorMessage: errorMessage,
          scrollController: controller,
          onClose: () {},
          onRetry: () {},
          onSelected: (_) {},
          onAdvertise: () {},
          ad: ad,
        ),
      ),
    );
  }

  Future<void> useTallSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  const locations = [
    PinnedLocation(
      name: 'Mango Eatery',
      address: '123 Mango Ave',
      latitude: 10.3157,
      longitude: 123.8854,
    ),
    PinnedLocation(
      name: 'Guava Grill',
      address: '45 Guava Road',
      latitude: 10.3157,
      longitude: 123.8854,
    ),
  ];

  testWidgets('shows the ad after the last partner location', (tester) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      buildSheet(
        locations: locations,
        ad: const SizedBox(key: _adKey, height: 60),
      ),
    );

    expect(find.byKey(_adKey), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(_adKey)).dy,
      greaterThan(tester.getTopLeft(find.text('Guava Grill')).dy),
    );
  });

  testWidgets('hides the ad while partner locations are loading', (
    tester,
  ) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      buildSheet(
        locations: locations,
        isLoading: true,
        ad: const SizedBox(key: _adKey, height: 60),
      ),
    );

    expect(find.byKey(_adKey), findsNothing);
  });

  testWidgets('hides the ad when partner locations fail to load', (
    tester,
  ) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      buildSheet(
        locations: const [],
        errorMessage: "Couldn't load partner locations.",
        ad: const SizedBox(key: _adKey, height: 60),
      ),
    );

    expect(find.text("Couldn't load partner locations"), findsOneWidget);
    expect(find.byKey(_adKey), findsNothing);
  });

  testWidgets('hides the ad when the category has no partner locations', (
    tester,
  ) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      buildSheet(
        locations: const [],
        ad: const SizedBox(key: _adKey, height: 60),
      ),
    );

    expect(find.text('No partner locations here yet.'), findsOneWidget);
    expect(find.byKey(_adKey), findsNothing);
  });
}
