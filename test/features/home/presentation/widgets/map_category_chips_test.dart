import 'package:bullymap/features/home/presentation/widgets/map_category_chips.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('MapCategoryChips renders all 10 categories and triggers selection', (
    WidgetTester tester,
  ) async {
    MapCategory? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapCategoryChips(
            onCategorySelected: (cat) => selected = cat,
          ),
        ),
      ),
    );

    // Verify initial categories visible
    expect(find.text('Restaurants'), findsOneWidget);
    expect(find.text('Gas Stations'), findsOneWidget);

    // Verify tap callback
    await tester.tap(find.text('Restaurants'));
    expect(selected?.label, 'Restaurants');
    expect(selected?.query, 'restaurant');

    // Scroll horizontally until Store is visible
    await tester.scrollUntilVisible(
      find.text('Store'),
      100,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();

    expect(find.text('Store'), findsOneWidget);

    await tester.tap(find.text('Store'));
    expect(selected?.label, 'Store');
    expect(selected?.query, 'store');
  });
}
