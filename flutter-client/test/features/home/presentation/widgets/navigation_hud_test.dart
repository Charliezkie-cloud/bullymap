import 'package:bullymap/features/home/controllers/navigation_controller.dart';
import 'package:bullymap/features/home/data/models/navigation_step.dart';
import 'package:bullymap/features/home/presentation/widgets/navigation_hud.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

NavigationStep _step(String instruction) {
  return NavigationStep.fromJson({
    'distance': 120.0,
    'duration': 15.0,
    'maneuver': {
      'instruction': instruction,
      'type': 'turn',
      'modifier': 'right',
      'location': [0.0, 0.0],
    },
  });
}

void _resetNavigationState() {
  NavigationController.isNavigating.value = false;
  NavigationController.hasArrived.value = false;
  NavigationController.activeRoute.value = null;
  NavigationController.currentStep.value = null;
  NavigationController.remainingDistance.value = 0.0;
}

void main() {
  setUp(_resetNavigationState);

  testWidgets('turn change slides the old step out and the new step in', (
    tester,
  ) async {
    final firstStep = _step('Turn right on Main Street');
    final secondStep = _step('Turn right on Oak Avenue');

    NavigationController.isNavigating.value = true;
    NavigationController.currentStep.value = firstStep;

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: NavigationHud())),
    );

    expect(find.text(firstStep.instruction), findsOneWidget);

    NavigationController.currentStep.value = secondStep;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text(firstStep.instruction), findsOneWidget);
    expect(find.text(secondStep.instruction), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text(firstStep.instruction), findsNothing);
    expect(find.text(secondStep.instruction), findsOneWidget);

    _resetNavigationState();
  });
}
