import 'package:bullymap/features/home/controllers/navigation_controller.dart';
import 'package:bullymap/features/home/data/models/navigation_route.dart';
import 'package:bullymap/features/home/data/models/navigation_step.dart';
import 'package:bullymap/features/home/presentation/widgets/navigation_pip_hud.dart';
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

NavigationRoute _route() {
  return NavigationRoute.fromJson({
    'distance': 2000.0,
    'duration': 600.0,
    'geometry': {
      'coordinates': [
        [0.0, 0.0],
        [0.01, 0.01],
      ],
    },
    'legs': [
      {
        'steps': [
          {
            'distance': 120.0,
            'duration': 15.0,
            'maneuver': {
              'instruction': 'Turn right on Main Street',
              'type': 'turn',
              'modifier': 'right',
              'location': [0.0, 0.0],
            },
          },
        ],
      },
    ],
  });
}

void _resetNavigationState() {
  NavigationController.isNavigating.value = false;
  NavigationController.hasArrived.value = false;
  NavigationController.activeRoute.value = null;
  NavigationController.currentStep.value = null;
  NavigationController.remainingDistance.value = 0.0;
  NavigationController.remainingDuration.value = 0.0;
}

void main() {
  setUp(_resetNavigationState);

  testWidgets('shows the next maneuver and the remaining trip', (tester) async {
    NavigationController.isNavigating.value = true;
    NavigationController.currentStep.value = _step('Turn right on Main Street');
    NavigationController.activeRoute.value = _route();
    NavigationController.remainingDistance.value = 1000.0;

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: NavigationPipHud())),
    );

    expect(find.text('120 m'), findsOneWidget);
    expect(find.text('Turn right on Main Street'), findsOneWidget);
    expect(find.text('5 min • 1.0 km'), findsOneWidget);
  });

  testWidgets('shows arrival instead of the remaining trip', (tester) async {
    NavigationController.hasArrived.value = true;

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: NavigationPipHud())),
    );

    expect(find.text('Arrived!'), findsOneWidget);
    expect(find.textContaining('min •'), findsNothing);
  });
}
