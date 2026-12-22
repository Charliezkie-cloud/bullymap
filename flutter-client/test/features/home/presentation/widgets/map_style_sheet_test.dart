import 'package:bullymap/features/home/controllers/map_style_controller.dart';
import 'package:bullymap/features/home/presentation/widgets/map_style_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

void main() {
  testWidgets('MapStyleSheet lists styles and returns the tapped style', (
    WidgetTester tester,
  ) async {
    MapStyleOption? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (context) =>
                    MapStyleSheet(onSelected: (option) => selected = option),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Map style'), findsOneWidget);
    expect(find.text('Auto'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Satellite Streets'),
      100,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Satellite Streets'));
    await tester.pumpAndSettle();

    expect(selected?.label, 'Satellite Streets');
    expect(selected?.styleUri, MapboxStyles.SATELLITE_STREETS);
  });
}
