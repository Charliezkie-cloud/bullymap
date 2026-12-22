import 'package:bullymap/features/home/controllers/map_controller.dart';
import 'package:bullymap/features/home/controllers/navigation_controller.dart';
import 'package:bullymap/features/home/presentation/widgets/navigation_hud.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

void main() {
  setUp(() {
    NavigationController.isNavigating.value = false;
    NavigationController.hasArrived.value = false;
    NavigationController.activeRoute.value = null;
    NavigationController.currentStep.value = null;
    NavigationController.remainingDistance.value = 0.0;
    MapController.pinnedPoint.value = null;
  });

  testWidgets('Navigate again drops the pinned destination', (tester) async {
    NavigationController.isNavigating.value = true;
    NavigationController.hasArrived.value = true;
    MapController.pinnedPoint.value = Point(coordinates: Position(1.0, 2.0));

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: NavigationHud())),
    );
    await tester.pump();

    expect(find.text('Navigate again'), findsOneWidget);
    expect(MapController.pinnedPoint.value, isNotNull);

    await tester.tap(find.text('Navigate again'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(NavigationController.isNavigating.value, isFalse);
    expect(MapController.pinnedPoint.value, isNull);
  });
}
