import 'package:bullymap/features/home/presentation/screens/advertise_location_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void useTallSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<ValueGetter<bool?>> pumpScreen(
    WidgetTester tester,
    AdvertiseLocationScreen screen,
  ) async {
    bool? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context)
                      .push<bool>(MaterialPageRoute(builder: (_) => screen));
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    return () => result;
  }

  testWidgets('submits trimmed values with the captured location', (
    tester,
  ) async {
    useTallSurface(tester);
    AdvertiseLocationValues? submitted;

    final result = await pumpScreen(
      tester,
      AdvertiseLocationScreen(
        initialCategory: 'Restaurants',
        captureLocation: () async => (latitude: 10.3157, longitude: 123.8854),
        onSubmit: (values) async => submitted = values,
      ),
    );

    expect(find.text('Location captured'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      '  Mango Eatery  ',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      '  owner@mango.test  ',
    );
    await tester.enterText(
      find.byType(TextFormField).at(2),
      '  123 Mango Ave  ',
    );
    await tester.enterText(find.byType(TextFormField).at(3), '  09171234567  ');
    await tester.enterText(
      find.byType(TextFormField).at(4),
      '  https://mango.test/logo.png  ',
    );

    await tester.tap(find.text('Submit location'));
    await tester.pumpAndSettle();

    expect(submitted, isNotNull);
    expect(submitted!.name, 'Mango Eatery');
    expect(submitted!.category, 'Restaurants');
    expect(submitted!.latitude, 10.3157);
    expect(submitted!.longitude, 123.8854);
    expect(submitted!.address, '123 Mango Ave');
    expect(submitted!.phone, '09171234567');
    expect(submitted!.email, 'owner@mango.test');
    expect(submitted!.logoUrl, 'https://mango.test/logo.png');
    expect(result(), isTrue);
  });

  testWidgets('requires a location name before submitting', (tester) async {
    useTallSurface(tester);
    var submitted = false;

    await pumpScreen(
      tester,
      AdvertiseLocationScreen(
        captureLocation: () async => (latitude: 10.3157, longitude: 123.8854),
        onSubmit: (_) async => submitted = true,
      ),
    );

    await tester.tap(find.text('Submit location'));
    await tester.pump();

    expect(find.text('Enter your location name'), findsOneWidget);
    expect(submitted, isFalse);
  });

  testWidgets('requires a valid email address before submitting', (
    tester,
  ) async {
    useTallSurface(tester);
    var submitted = false;

    await pumpScreen(
      tester,
      AdvertiseLocationScreen(
        captureLocation: () async => (latitude: 10.3157, longitude: 123.8854),
        onSubmit: (_) async => submitted = true,
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Mango Eatery');
    await tester.tap(find.text('Submit location'));
    await tester.pump();

    expect(find.text('Enter your email address'), findsOneWidget);
    expect(submitted, isFalse);

    await tester.enterText(find.byType(TextFormField).at(1), 'not-an-email');
    await tester.tap(find.text('Submit location'));
    await tester.pump();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(submitted, isFalse);
  });

  testWidgets('keeps the form open when saving fails', (tester) async {
    useTallSurface(tester);

    await pumpScreen(
      tester,
      AdvertiseLocationScreen(
        captureLocation: () async => (latitude: 10.3157, longitude: 123.8854),
        onSubmit: (_) async => throw Exception('save failed'),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Mango Eatery');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'owner@mango.test',
    );
    await tester.tap(find.text('Submit location'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text("Couldn't save your location. Try again."),
      findsOneWidget,
    );
    expect(find.text('Advertise your location'), findsOneWidget);
  });

  testWidgets('retries location capture after a failure', (tester) async {
    useTallSurface(tester);
    var attempts = 0;

    await pumpScreen(
      tester,
      AdvertiseLocationScreen(
        captureLocation: () async {
          attempts++;
          if (attempts == 1) throw Exception('location unavailable');
          return (latitude: 10.3157, longitude: 123.8854);
        },
        onSubmit: (_) async {},
      ),
    );

    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Location captured'), findsOneWidget);
  });
}
