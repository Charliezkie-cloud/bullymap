import 'package:bullymap/core/services/admob_service.dart';
import 'package:bullymap/features/settings/presentation/widgets/settings_card.dart';
import 'package:material_ui/material_ui.dart';

class PrivacyOptionsSection extends StatefulWidget {
  const PrivacyOptionsSection({super.key});

  // Widget methods
  @override
  State<PrivacyOptionsSection> createState() => _PrivacyOptionsSectionState();
}

class _PrivacyOptionsSectionState extends State<PrivacyOptionsSection> {
  bool _isOpening = false;

  // Methods
  Future<void> _openPrivacyOptions() async {
    if (_isOpening) return;

    setState(() => _isOpening = true);
    final opened = await AdMobService.showPrivacyOptionsForm();
    if (!mounted) return;

    setState(() => _isOpening = false);
    if (opened) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Couldn't open privacy options. Try again."),
      ),
    );
  }

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AdMobService.isPrivacyOptionsRequired,
      builder: (context, isRequired, _) {
        if (!isRequired) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: 24),
          child: SettingsCard(
            title: 'Privacy',
            children: [
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy options'),
                subtitle: const Text('Manage your ad privacy choices'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _isOpening ? null : _openPrivacyOptions,
              ),
            ],
          ),
        );
      },
    );
  }
}
