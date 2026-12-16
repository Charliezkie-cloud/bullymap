import 'package:bullymap/features/home/data/models/location_suggestion.dart';
import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/widgets/location_details_sheet.dart';
import 'package:bullymap/features/home/presentation/widgets/map_category_result_sheet.dart';
import 'package:bullymap/features/home/presentation/widgets/map_search_result_sheet.dart';
import 'package:bullymap/widgets/banner_ad_skeleton.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _adKey = Key('sheet-ad');

void main() {
  late ScrollController controller;

  setUp(() {
    controller = ScrollController();
  });

  tearDown(() {
    controller.dispose();
  });

  Future<void> useTallSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  Widget wrap(Widget child) {
    return MaterialApp(home: Scaffold(body: child));
  }

  const location = PinnedLocation(
    name: 'Mango Eatery',
    address: '123 Mango Ave',
    latitude: 10.3157,
    longitude: 123.8854,
  );
  const suggestions = [
    LocationSuggestion(
      mapboxId: 'first',
      name: 'First Place',
      placeFormatted: 'First Street',
    ),
  ];
  const locations = [
    PinnedLocation(
      name: 'Guava Grill',
      address: '45 Guava Road',
      latitude: 10.3157,
      longitude: 123.8854,
    ),
  ];

  testWidgets('location sheet shows a banner skeleton until the ad is shown', (
    tester,
  ) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      wrap(
        LocationDetailsSheet(
          location: null,
          isLoading: true,
          scrollController: controller,
          onClose: () {},
          onStartNavigation: (_) {},
          ad: const SizedBox(key: _adKey, height: 60),
        ),
      ),
    );

    expect(find.byType(BannerAdSkeleton), findsOneWidget);
    expect(find.byKey(_adKey), findsNothing);

    await tester.pumpWidget(
      wrap(
        LocationDetailsSheet(
          location: location,
          isLoading: false,
          scrollController: controller,
          onClose: () {},
          onStartNavigation: (_) {},
          ad: const SizedBox(key: _adKey, height: 60),
        ),
      ),
    );

    expect(find.byType(BannerAdSkeleton), findsNothing);
    expect(find.byKey(_adKey), findsOneWidget);
  });

  testWidgets('search sheet shows a banner skeleton until the ad is shown', (
    tester,
  ) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      wrap(
        MapSearchResultSheet(
          suggestions: const [],
          isLoading: true,
          scrollController: controller,
          onClose: () {},
          ad: const SizedBox(key: _adKey, height: 60),
        ),
      ),
    );

    expect(find.byType(BannerAdSkeleton), findsOneWidget);
    expect(find.byKey(_adKey), findsNothing);

    await tester.pumpWidget(
      wrap(
        MapSearchResultSheet(
          suggestions: suggestions,
          isLoading: false,
          scrollController: controller,
          onClose: () {},
          ad: const SizedBox(key: _adKey, height: 60),
        ),
      ),
    );

    expect(find.byType(BannerAdSkeleton), findsNothing);
    expect(find.byKey(_adKey), findsOneWidget);
  });

  testWidgets('category sheet shows a banner skeleton until the ad is shown', (
    tester,
  ) async {
    await useTallSurface(tester);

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
          ad: const SizedBox(key: _adKey, height: 60),
        ),
      ),
    );

    expect(find.byType(BannerAdSkeleton), findsOneWidget);
    expect(find.byKey(_adKey), findsNothing);

    await tester.pumpWidget(
      wrap(
        MapCategoryResultSheet(
          title: 'Restaurants',
          locations: locations,
          isLoading: false,
          scrollController: controller,
          onClose: () {},
          onRetry: () {},
          onSelected: (_) {},
          onAdvertise: () {},
          ad: const SizedBox(key: _adKey, height: 60),
        ),
      ),
    );

    expect(find.byType(BannerAdSkeleton), findsNothing);
    expect(find.byKey(_adKey), findsOneWidget);
  });
}
