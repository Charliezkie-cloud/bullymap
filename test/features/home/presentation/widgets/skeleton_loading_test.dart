import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/widgets/location_details_sheet.dart';
import 'package:bullymap/features/home/presentation/widgets/map_category_result_sheet.dart';
import 'package:bullymap/features/home/presentation/widgets/map_search_result_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeletonizer/skeletonizer.dart';

void main() {
  late ScrollController controller;

  setUp(() {
    controller = ScrollController();
  });

  tearDown(() {
    controller.dispose();
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      home: Scaffold(body: SizedBox(height: 600, child: child)),
    );
  }

  testWidgets('location details loading shows a skeleton', (tester) async {
    await tester.pumpWidget(
      wrap(
        LocationDetailsSheet(
          location: null,
          isLoading: true,
          onClose: () {},
          onStartNavigation: (_) {},
          scrollController: controller,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      find.byWidgetPredicate((widget) => widget is Skeletonizer),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('location details data hides the skeleton', (tester) async {
    await tester.pumpWidget(
      wrap(
        LocationDetailsSheet(
          location: const PinnedLocation(
            name: 'Mango Eatery',
            address: '123 Mango Ave',
            latitude: 10.3157,
            longitude: 123.8854,
          ),
          isLoading: false,
          onClose: () {},
          onStartNavigation: (_) {},
          scrollController: controller,
        ),
      ),
    );

    expect(find.text('Mango Eatery'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is Skeletonizer),
      findsNothing,
    );
  });

  testWidgets('search results loading shows a skeleton', (tester) async {
    await tester.pumpWidget(
      wrap(
        MapSearchResultSheet(
          suggestions: const [],
          isLoading: true,
          scrollController: controller,
          onClose: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      find.byWidgetPredicate((widget) => widget is Skeletonizer),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('category results loading shows a skeleton', (tester) async {
    await tester.pumpWidget(
      wrap(
        MapCategoryResultSheet(
          title: 'Restaurants',
          locations: const [],
          isLoading: true,
          scrollController: controller,
          onClose: () {},
          onRetry: () {},
          onSelected: (_) {},
          onAdvertise: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      find.byWidgetPredicate((widget) => widget is Skeletonizer),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
