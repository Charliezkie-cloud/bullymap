import 'package:bullymap/features/settings/presentation/screens/open_source_licenses_screen.dart';
import 'package:material_ui/material_ui.dart';

class AboutSection extends StatelessWidget {
  // Constants
  static const _appName = 'Bully Map';
  // Keep in sync with the version in pubspec.yaml.
  static const _appVersion = '1.0.0';
  static const _description = 'A Map with attitude for iOS and Android';

  const AboutSection({super.key});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ListTile(
          leading: Icon(Icons.info_outline),
          title: Text(_appName),
          subtitle: Text(_description),
        ),
        const ListTile(
          leading: Icon(Icons.tag),
          title: Text('Version'),
          trailing: Text(_appVersion),
        ),
        ListTile(
          leading: const Icon(Icons.description_outlined),
          title: const Text('Open source licenses'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (context) => const OpenSourceLicensesScreen(),
            ),
          ),
        ),
      ],
    );
  }
}
