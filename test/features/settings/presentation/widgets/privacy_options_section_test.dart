import 'package:bullymap/core/services/admob_service.dart';
import 'package:bullymap/features/settings/presentation/widgets/privacy_options_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() {
    AdMobService.isPrivacyOptionsRequired.value = false;
  });

  tearDown(() {
    AdMobService.isPrivacyOptionsRequired.value = false;
  });

  testWidgets('hides privacy options when UMP does not require them', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PrivacyOptionsSection())),
    );

    expect(find.text('Privacy options'), findsNothing);
  });

  testWidgets('shows privacy options when UMP requires them', (tester) async {
    AdMobService.isPrivacyOptionsRequired.value = true;

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PrivacyOptionsSection())),
    );

    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('Privacy options'), findsOneWidget);
    expect(find.text('Manage your ad privacy choices'), findsOneWidget);
  });
}
