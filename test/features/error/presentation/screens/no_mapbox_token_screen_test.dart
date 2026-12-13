import 'package:bullymap/features/error/presentation/screens/no_mapbox_token_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('NoMapboxTokenScreen renders message and icon', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: NoMapboxTokenScreen()));

    expect(find.text('No Mapbox Token Found'), findsOneWidget);
    expect(
      find.text(
        'The application did not receive any Mapbox access token.\nPlease provide a valid MAPBOX_ACCESS_TOKEN via environment configuration.',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.key_off_outlined), findsOneWidget);
  });
}
