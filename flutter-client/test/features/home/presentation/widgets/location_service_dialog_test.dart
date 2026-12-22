import 'package:bullymap/core/services/location_service.dart';
import 'package:bullymap/features/home/presentation/widgets/location_service_dialog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('flutter.baseflow.com/geolocator');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    LocationService.isServiceEnabled.value = false;
    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == 'openLocationSettings') return true;
      return null;
    });
  });

  tearDown(() {
    LocationService.isServiceEnabled.value = true;
    messenger.setMockMethodCallHandler(methodChannel, null);
  });

  Widget buildApp() {
    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showLocationServiceDialog(context),
            child: const Text('Show'),
          ),
        ),
      ),
    );
  }

  testWidgets('closes when location services turn on', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();

    expect(find.text('Location Services Required'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);

    LocationService.isServiceEnabled.value = true;
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Location Services Required'), findsNothing);
  });

  testWidgets('Cancel closes without opening settings', (tester) async {
    var openCalls = 0;
    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == 'openLocationSettings') {
        openCalls++;
        return true;
      }
      return null;
    });

    await tester.pumpWidget(buildApp());
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Location Services Required'), findsNothing);
    expect(openCalls, 0);
  });

  testWidgets('Open Settings requests the device location settings', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      if (call.method == 'openLocationSettings') {
        calls.add(call);
        return true;
      }
      return null;
    });

    await tester.pumpWidget(buildApp());
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Settings'));
    await tester.pump();

    expect(calls.map((call) => call.method), ['openLocationSettings']);
    expect(find.text('Location Services Required'), findsOneWidget);

    LocationService.isServiceEnabled.value = true;
    await tester.pumpAndSettle();
  });
}
