import 'package:bullymap/features/settings/presentation/widgets/about_section.dart';
import 'package:bullymap/features/settings/presentation/widgets/feedback_section.dart';
import 'package:bullymap/features/settings/presentation/widgets/privacy_options_section.dart';
import 'package:bullymap/features/settings/presentation/widgets/settings_card.dart';
import 'package:bullymap/features/settings/presentation/widgets/theme_setting_tile.dart';
import 'package:bullymap/features/settings/presentation/widgets/voice_setting_section.dart';
import 'package:material_ui/material_ui.dart';

class SettingsScreen extends StatelessWidget {
  // Constants
  final String title;

  const SettingsScreen({super.key, required this.title});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          // Bottom padding keeps the last card above the floating nav bar.
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 120),
          children: [
            Text(
              title,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            const SettingsCard(
              title: 'Preferences',
              children: [ThemeSettingTile(), VoiceSettingSection()],
            ),
            const SizedBox(height: 24),
            const SettingsCard(title: 'About', children: [AboutSection()]),
            const PrivacyOptionsSection(),
            const SizedBox(height: 24),
            const SettingsCard(
              title: 'Feedback',
              children: [FeedbackSection()],
            ),
          ],
        ),
      ),
    );
  }
}
