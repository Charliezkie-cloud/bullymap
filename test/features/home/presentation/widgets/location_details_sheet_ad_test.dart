import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/widgets/location_details_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _adKey = Key('location-ad');

void main() {
  late ScrollController controller;

  setUp(() {
    controller = ScrollController();
  });

  tearDown(() {
    controller.dispose();
  });

  Widget buildSheet({
    PinnedLocation? location,
    bool isLoading = false,
    Widget? ad,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: LocationDetailsSheet(
          location: location,
          isLoading: isLoading,
          scrollController: controller,
          onClose: () {},
          onStartNavigation: (_) {},
          onCall: (_) {},
          onCopyEmail: (_) {},
          onShare: (_) {},
          ad: ad,
        ),
      ),
    );
  }

  Future<void> useTallSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  const location = PinnedLocation(
    name: 'Mango Eatery',
    address: '123 Mango Ave',
    latitude: 10.3157,
    longitude: 123.8854,
  );

  testWidgets('shows the ad below the place actions', (tester) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      buildSheet(
        location: location,
        ad: const SizedBox(key: _adKey, height: 60),
      ),
    );

    expect(find.byKey(_adKey), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(_adKey)).dy,
      greaterThan(tester.getTopLeft(find.text('Start navigation')).dy),
    );
  });

  testWidgets('hides the ad while the place is loading', (tester) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      buildSheet(
        location: location,
        isLoading: true,
        ad: const SizedBox(key: _adKey, height: 60),
      ),
    );

    expect(find.byKey(_adKey), findsNothing);
  });

  testWidgets('hides the ad when there is no place to show', (tester) async {
    await useTallSurface(tester);

    await tester.pumpWidget(
      buildSheet(ad: const SizedBox(key: _adKey, height: 60)),
    );

    expect(find.text('No location information available'), findsOneWidget);
    expect(find.byKey(_adKey), findsNothing);
  });
}
