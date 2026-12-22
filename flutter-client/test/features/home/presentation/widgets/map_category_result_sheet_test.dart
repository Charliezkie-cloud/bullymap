import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/widgets/map_category_result_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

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
    ValueChanged<PinnedLocation>? onSelected,
    VoidCallback? onAdvertise,
    VoidCallback? onRetry,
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
          onRetry: onRetry ?? () {},
          onSelected: onSelected ?? (_) {},
          onAdvertise: onAdvertise ?? () {},
        ),
      ),
    );
  }

  testWidgets('renders local locations with address and phone', (tester) async {
    PinnedLocation? selected;

    await tester.pumpWidget(
      buildSheet(
        locations: const [
          PinnedLocation(
            name: 'Mango Eatery',
            address: '123 Mango Ave',
            latitude: 10.3157,
            longitude: 123.8854,
            phone: '09171234567',
          ),
        ],
        onSelected: (location) => selected = location,
      ),
    );

    expect(find.text('Restaurants'), findsOneWidget);
    expect(find.text('Mango Eatery'), findsOneWidget);
    expect(find.text('123 Mango Ave'), findsOneWidget);
    expect(find.text('09171234567'), findsOneWidget);

    await tester.tap(find.text('Mango Eatery'));
    expect(selected?.name, 'Mango Eatery');
  });

  testWidgets('shows the advertise CTA when the category is empty', (
    tester,
  ) async {
    var advertiseTapped = false;

    await tester.pumpWidget(
      buildSheet(
        locations: const [],
        onAdvertise: () => advertiseTapped = true,
      ),
    );

    expect(find.text('No partner locations here yet.'), findsOneWidget);
    expect(find.text('Want to advertise your location?'), findsOneWidget);

    await tester.tap(find.text('Want to advertise your location?'));
    expect(advertiseTapped, isTrue);
  });

  testWidgets('shows a spinner while loading', (tester) async {
    await tester.pumpWidget(buildSheet(locations: const [], isLoading: true));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Want to advertise your location?'), findsNothing);
  });

  testWidgets('shows an error with retry instead of the CTA', (tester) async {
    var retried = false;

    await tester.pumpWidget(
      buildSheet(
        locations: const [],
        errorMessage: "Couldn't load partner locations.",
        onRetry: () => retried = true,
      ),
    );

    expect(find.text("Couldn't load partner locations"), findsOneWidget);
    expect(find.text('Want to advertise your location?'), findsNothing);

    await tester.tap(find.text('Try again'));
    expect(retried, isTrue);
  });

  testWidgets('empty state can drag the sheet from peek toward full', (
    tester,
  ) async {
    final sheetController = DraggableScrollableController();
    addTearDown(sheetController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DraggableScrollableSheet(
            controller: sheetController,
            initialChildSize: 0.26,
            minChildSize: 0.0,
            maxChildSize: 0.92,
            snap: true,
            snapSizes: const [0.26, 0.5, 0.92],
            builder: (context, scrollController) {
              return MapCategoryResultSheet(
                title: 'Restaurants',
                locations: const [],
                scrollController: scrollController,
                onClose: () {},
                onRetry: () {},
                onSelected: (_) {},
                onAdvertise: () {},
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final before = sheetController.size;
    expect(before, closeTo(0.26, 0.01));

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();

    expect(sheetController.size, greaterThan(before));
  });
}
