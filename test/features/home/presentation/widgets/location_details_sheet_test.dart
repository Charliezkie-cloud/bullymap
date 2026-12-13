import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/widgets/location_details_sheet.dart';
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
    required PinnedLocation location,
    ValueChanged<PinnedLocation>? onStartNavigation,
    ValueChanged<PinnedLocation>? onCall,
    ValueChanged<PinnedLocation>? onCopyEmail,
    ValueChanged<PinnedLocation>? onShare,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: LocationDetailsSheet(
          location: location,
          isLoading: false,
          scrollController: controller,
          onClose: () {},
          onStartNavigation: onStartNavigation ?? (_) {},
          onCall: onCall,
          onCopyEmail: onCopyEmail,
          onShare: onShare,
        ),
      ),
    );
  }

  PinnedLocation customLocation({
    String? logoUrl,
    String? phone,
    String? email,
  }) {
    return PinnedLocation(
      name: 'Mango Eatery',
      address: '123 Mango Ave',
      latitude: 10.3157,
      longitude: 123.8854,
      phone: phone,
      email: email,
      logoUrl: logoUrl,
      isCustomLocation: true,
    );
  }

  testWidgets('shows the cached logo for a custom location', (tester) async {
    await tester.pumpWidget(
      buildSheet(
        location: customLocation(logoUrl: 'https://cdn.example.com/logo.png'),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.contain);
    expect(image.image, isA<ResizeImage>());
  });

  testWidgets('falls back to the pin for a custom location without a logo', (
    tester,
  ) async {
    await tester.pumpWidget(buildSheet(location: customLocation()));

    expect(find.byIcon(Icons.place_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('does not show a logo for a mapbox place', (tester) async {
    await tester.pumpWidget(
      buildSheet(
        location: const PinnedLocation(
          name: 'Selected place',
          address: '456 Search Street',
          latitude: 10.3157,
          longitude: 123.8854,
        ),
      ),
    );

    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.place_outlined), findsNothing);
  });

  testWidgets('shows the email address before the phone number', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSheet(
        location: customLocation(
          email: 'mango@example.com',
          phone: '09171234567',
        ),
      ),
    );

    expect(find.text('mango@example.com'), findsOneWidget);
    expect(find.text('09171234567'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Email')).dy,
      lessThan(tester.getTopLeft(find.text('Phone').first).dy),
    );
  });

  testWidgets('shows the actions in a horizontally scrolling row', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSheet(
        location: customLocation(
          email: 'mango@example.com',
          phone: '09171234567',
        ),
        onCall: (_) {},
        onCopyEmail: (_) {},
        onShare: (_) {},
      ),
    );

    expect(find.text('Start navigation'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Phone'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Copy email'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Share'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ListView && widget.scrollDirection == Axis.horizontal,
      ),
      findsOneWidget,
    );
  });

  testWidgets('invokes the matching action callbacks', (tester) async {
    PinnedLocation? called;
    PinnedLocation? copied;
    PinnedLocation? shared;

    final location = customLocation(
      email: 'mango@example.com',
      phone: '09171234567',
    );

    await tester.pumpWidget(
      buildSheet(
        location: location,
        onCall: (value) => called = value,
        onCopyEmail: (value) => copied = value,
        onShare: (value) => shared = value,
      ),
    );

    await tester.tap(find.widgetWithText(OutlinedButton, 'Phone'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Copy email'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Share'));

    expect(called, location);
    expect(copied, location);
    expect(shared, location);
  });

  testWidgets('hides contact actions when the location has none', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSheet(
        location: customLocation(),
        onCall: (_) {},
        onCopyEmail: (_) {},
        onShare: (_) {},
      ),
    );

    expect(find.widgetWithText(OutlinedButton, 'Phone'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Copy email'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Share'), findsOneWidget);
  });
}
