import 'package:bullymap/features/profile/presentation/widgets/places_pager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void _ignore(int page) {}

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('renders nothing while there is a single page', (tester) async {
    await tester.pumpWidget(
      _wrap(const PlacesPager(page: 0, pageCount: 1, onPageSelected: _ignore)),
    );

    expect(find.text('1'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  testWidgets('shows every page when the range is short', (tester) async {
    await tester.pumpWidget(
      _wrap(const PlacesPager(page: 0, pageCount: 3, onPageSelected: _ignore)),
    );

    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('…'), findsNothing);
  });

  testWidgets('selecting a page reports its index', (tester) async {
    var selected = -1;

    await tester.pumpWidget(
      _wrap(
        PlacesPager(
          page: 0,
          pageCount: 3,
          onPageSelected: (page) => selected = page,
        ),
      ),
    );

    await tester.tap(find.text('3'));

    expect(selected, 2);
  });

  testWidgets('windows long ranges with ellipses', (tester) async {
    await tester.pumpWidget(
      _wrap(const PlacesPager(page: 5, pageCount: 10, onPageSelected: _ignore)),
    );

    expect(find.text('1'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('…'), findsNWidgets(2));
  });

  testWidgets('previous and next step one page', (tester) async {
    var selected = -1;

    await tester.pumpWidget(
      _wrap(
        PlacesPager(
          page: 1,
          pageCount: 4,
          onPageSelected: (page) => selected = page,
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.chevron_left));
    expect(selected, 0);

    await tester.tap(find.byIcon(Icons.chevron_right));
    expect(selected, 2);
  });
}
