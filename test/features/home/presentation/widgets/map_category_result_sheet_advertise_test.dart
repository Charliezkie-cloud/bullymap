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
    required VoidCallback onAdvertise,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: MapCategoryResultSheet(
          title: 'Restaurants',
          locations: locations,
          scrollController: controller,
          onClose: () {},
          onRetry: () {},
          onSelected: (_) {},
          onAdvertise: onAdvertise,
        ),
      ),
    );
  }

  testWidgets('keeps the advertise CTA when the category has results', (
    tester,
  ) async {
    var advertiseTapped = false;

    await tester.pumpWidget(
      buildSheet(
        locations: const [
          PinnedLocation(
            name: 'Mango Eatery',
            address: '123 Mango Ave',
            latitude: 10.3157,
            longitude: 123.8854,
          ),
        ],
        onAdvertise: () => advertiseTapped = true,
      ),
    );

    expect(find.text('Mango Eatery'), findsOneWidget);
    expect(find.text('Want to advertise your location?'), findsOneWidget);

    await tester.tap(find.text('Want to advertise your location?'));
    expect(advertiseTapped, isTrue);
  });

  testWidgets('keeping the CTA does not block selecting a result', (
    tester,
  ) async {
    PinnedLocation? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapCategoryResultSheet(
            title: 'Restaurants',
            locations: const [
              PinnedLocation(
                name: 'Mango Eatery',
                address: '123 Mango Ave',
                latitude: 10.3157,
                longitude: 123.8854,
              ),
            ],
            scrollController: controller,
            onClose: () {},
            onRetry: () {},
            onSelected: (location) => selected = location,
            onAdvertise: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mango Eatery'));
    expect(selected?.name, 'Mango Eatery');
  });
}
