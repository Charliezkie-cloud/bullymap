import 'package:bullymap/widgets/app_bottom_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('slides away when hidden and slides back when visible', (
    tester,
  ) async {
    var isVisible = true;
    late StateSetter rebuild;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;

            return Scaffold(
              bottomNavigationBar: AppBottomNavigation(
                selectedIndex: 0,
                onDestinationSelected: (_) {},
                isVisible: isVisible,
              ),
            );
          },
        ),
      ),
    );

    final visibleHeight = tester
        .getSize(find.byType(AppBottomNavigation))
        .height;
    expect(visibleHeight, greaterThan(0));

    rebuild(() => isVisible = false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 175));
    final slidingHeight = tester
        .getSize(find.byType(AppBottomNavigation))
        .height;
    expect(slidingHeight, greaterThan(0));
    expect(slidingHeight, lessThan(visibleHeight));

    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppBottomNavigation)).height, 0);

    rebuild(() => isVisible = true);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(AppBottomNavigation)).height,
      visibleHeight,
    );
  });
}
