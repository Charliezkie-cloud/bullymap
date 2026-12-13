import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/widgets/location_details_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ScrollController controller;

  const location = PinnedLocation(
    name: 'Mango Eatery',
    address: '123 Mango Avenue',
    latitude: 10.3157,
    longitude: 123.8854,
  );

  setUp(() {
    controller = ScrollController();
  });

  tearDown(() {
    controller.dispose();
  });

  Widget buildSheet({
    bool isFavorite = false,
    bool isFavoriteLoading = false,
    VoidCallback? onToggleFavorite,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: LocationDetailsSheet(
          location: location,
          isLoading: false,
          scrollController: controller,
          onClose: () {},
          onStartNavigation: (_) {},
          isFavorite: isFavorite,
          isFavoriteLoading: isFavoriteLoading,
          onToggleFavorite: onToggleFavorite,
        ),
      ),
    );
  }

  testWidgets('shows a filled star for a favorite and toggles it', (
    tester,
  ) async {
    var toggled = false;

    await tester.pumpWidget(
      buildSheet(isFavorite: true, onToggleFavorite: () => toggled = true),
    );

    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    expect(find.byTooltip('Remove from favorites'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.star_rounded));

    expect(toggled, isTrue);
  });

  testWidgets('shows an outline star for a non-favorite', (tester) async {
    await tester.pumpWidget(buildSheet(onToggleFavorite: () {}));

    expect(find.byIcon(Icons.star_border_rounded), findsOneWidget);
    expect(find.byTooltip('Add to favorites'), findsOneWidget);
  });

  testWidgets('disables the star while the favorite state is loading', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSheet(isFavoriteLoading: true, onToggleFavorite: () {}),
    );

    final button = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.star_border_rounded),
    );

    expect(button.onPressed, isNull);
  });

  testWidgets('hides the star when favorites are unavailable', (tester) async {
    await tester.pumpWidget(buildSheet());

    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(find.byIcon(Icons.star_border_rounded), findsNothing);
  });
}
