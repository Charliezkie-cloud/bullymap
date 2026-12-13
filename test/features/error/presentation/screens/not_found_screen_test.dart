import 'package:bullymap/features/error/presentation/screens/not_found_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('NotFoundScreen renders default message and home button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: NotFoundScreen()));

    expect(find.text('Page Not Found'), findsOneWidget);
    expect(find.text('The requested page could not be found.'), findsOneWidget);
    expect(find.text('Go to Home'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('NotFoundScreen renders error details when provided', (
    WidgetTester tester,
  ) async {
    final error = Exception('Route failure');

    await tester.pumpWidget(MaterialApp(home: NotFoundScreen(error: error)));

    expect(find.text('Exception: Route failure'), findsOneWidget);
  });
}
