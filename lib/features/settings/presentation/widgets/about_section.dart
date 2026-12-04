import 'package:flutter/material.dart';

class AboutSection extends StatelessWidget {
  // Constants
  static const _appName = 'Bully Map';
  // Keep in sync with the version in pubspec.yaml.
  static const _appVersion = '1.0.0';
  static const _description = 'A geolocation and map app for iOS and Android.';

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
          onTap: () => showLicensePage(
            context: context,
            applicationName: _appName,
            applicationVersion: _appVersion,
          ),
        ),
      ],
    );
  }
}
