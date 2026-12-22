import 'package:bullymap/features/profile/presentation/widgets/profile_details_card.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_identity_card.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_state_views.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeletonizer/skeletonizer.dart';

void main() {
  Widget wrap() {
    return const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: ProfileHeaderSkeleton()),
      ),
    );
  }

  testWidgets('profile loading shows a skeleton', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      find.byWidgetPredicate((widget) => widget is Skeletonizer),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile skeleton mirrors the populated cards', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(ProfileIdentityCard), findsOneWidget);
    expect(find.byType(ProfileDetailsCard), findsOneWidget);
  });
}
