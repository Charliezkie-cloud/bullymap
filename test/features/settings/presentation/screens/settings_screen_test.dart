import 'package:bullymap/core/services/voice_preferences.dart';
import 'package:bullymap/core/theme/theme_controller.dart';
import 'package:bullymap/features/settings/presentation/screens/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeController.themeMode.value = ThemeMode.system;
    VoicePreferences.language.value = VoiceLanguage.cebuano;
    VoicePreferences.voiceId.value = VoicePreferences.defaultVoiceId;
  });

  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(home: SettingsScreen(title: 'Settings')),
    );
  }

  testWidgets('renders the theme, voice, about and feedback sections', (
    tester,
  ) async {
    await pumpSettings(tester);

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Voice language'), findsOneWidget);
    expect(find.text('Cebuano'), findsWidgets);
    expect(find.text('Jam (Female)'), findsOneWidget);
    expect(find.text('Version'), findsOneWidget);
    expect(find.text('Send feedback'), findsOneWidget);
  });

  testWidgets('changing the theme updates the controller', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.byType(DropdownButton<ThemeMode>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();

    expect(ThemeController.themeMode.value, ThemeMode.dark);
  });

  testWidgets('choosing English shows the English voice characters', (
    tester,
  ) async {
    await pumpSettings(tester);

    await tester.tap(find.byType(DropdownButton<VoiceLanguage>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    expect(VoicePreferences.language.value, VoiceLanguage.english);
    expect(find.text('David (Male)'), findsOneWidget);
    expect(find.text('Yas (Female)'), findsOneWidget);
  });

  testWidgets('choosing Tagalog shows the Tagalog voice character', (
    tester,
  ) async {
    await pumpSettings(tester);

    await tester.tap(find.byType(DropdownButton<VoiceLanguage>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tagalog').last);
    await tester.pumpAndSettle();

    expect(VoicePreferences.language.value, VoiceLanguage.tagalog);
    expect(VoicePreferences.voiceId.value, 'amari');
    expect(find.text('Amari (Female)'), findsOneWidget);
    expect(find.text('Jam (Female)'), findsNothing);
  });

  testWidgets('feedback dialog copies the feedback email', (tester) async {
    String? clipboardText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboardText =
              (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await pumpSettings(tester);

    await tester.tap(find.text('Send feedback'));
    await tester.pumpAndSettle();
    expect(find.textContaining('charleshenrytinoy8@gmail.com'), findsOneWidget);

    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();

    expect(clipboardText, 'charleshenrytinoy8@gmail.com');
    expect(find.text('Email address copied'), findsOneWidget);
  });
}
