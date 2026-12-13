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

  Widget buildSheet(PinnedLocation location) {
    return MaterialApp(
      home: Scaffold(
        body: MapCategoryResultSheet(
          title: 'Restaurants',
          locations: [location],
          scrollController: controller,
          onClose: () {},
          onRetry: () {},
          onSelected: (_) {},
          onAdvertise: () {},
        ),
      ),
    );
  }

  PinnedLocation location({String? logoUrl}) {
    return PinnedLocation(
      name: 'Mango Eatery',
      address: '123 Mango Ave',
      latitude: 10.3157,
      longitude: 123.8854,
      logoUrl: logoUrl,
    );
  }

  testWidgets('shows the default pin icon when the logo url is null', (
    tester,
  ) async {
    await tester.pumpWidget(buildSheet(location()));

    expect(find.byIcon(Icons.place_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('shows the default pin icon for a blank logo url', (
    tester,
  ) async {
    await tester.pumpWidget(buildSheet(location(logoUrl: '   ')));

    expect(find.byIcon(Icons.place_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('ignores logo urls that are not http or https', (tester) async {
    await tester.pumpWidget(
      buildSheet(location(logoUrl: 'ftp://cdn.example.com/logo.png')),
    );

    expect(find.byIcon(Icons.place_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('shows a contained, decode-capped logo for a valid url', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSheet(location(logoUrl: 'https://cdn.example.com/logo.png')),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.contain);
    expect(image.image, isA<ResizeImage>());
    expect(find.text('Mango Eatery'), findsOneWidget);
    expect(find.text('123 Mango Ave'), findsOneWidget);
  });

  testWidgets('falls back to the pin icon when the logo fails to load', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSheet(location(logoUrl: 'https://cdn.example.com/missing.png')),
    );

    // The test binding answers every HTTP request with a 400, so the image
    // stream always fails and exercises the errorBuilder fallback.
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.place_outlined), findsOneWidget);
  });
}
