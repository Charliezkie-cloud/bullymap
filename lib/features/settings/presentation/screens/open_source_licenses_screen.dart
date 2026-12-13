import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class OpenSourceLicensesScreen extends StatefulWidget {
  const OpenSourceLicensesScreen({super.key});

  @override
  State<OpenSourceLicensesScreen> createState() =>
      _OpenSourceLicensesScreenState();
}

class _OpenSourceLicensesScreenState extends State<OpenSourceLicensesScreen> {
  late final Future<List<_LicensePackage>> _packages = _loadPackages();

  Future<List<_LicensePackage>> _loadPackages() async {
    final groups = <String, List<LicenseEntry>>{};
    await for (final license in LicenseRegistry.licenses) {
      for (final package in license.packages) {
        final title = _formatLicenseTitle(package);
        if (title.isEmpty) {
          continue;
        }
        groups.putIfAbsent(title, () => <LicenseEntry>[]).add(license);
      }
    }

    final packages = <_LicensePackage>[
      for (final group in groups.entries)
        _LicensePackage(group.key, group.value),
    ];
    packages.sort((a, b) {
      final byLength = b.title.length.compareTo(a.title.length);
      return byLength != 0 ? byLength : a.title.compareTo(b.title);
    });
    return packages;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Open source licenses')),
      body: FutureBuilder<List<_LicensePackage>>(
        future: _packages,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load licenses.'));
          }
          final packages = snapshot.data;
          if (packages == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView.builder(
            itemCount: packages.length,
            itemBuilder: (context, index) {
              final package = packages[index];
              return ListTile(
                title: Text(package.title),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) =>
                        _LicenseDetailScreen(package: package),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LicenseDetailScreen extends StatelessWidget {
  const _LicenseDetailScreen({required this.package});

  final _LicensePackage package;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          package.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(18),
        itemCount: package.paragraphs.length,
        itemBuilder: (context, index) {
          final paragraph = package.paragraphs[index];
          final indent = paragraph.indent == LicenseParagraph.centeredIndent
              ? 0
              : paragraph.indent;
          return Padding(
            padding: EdgeInsetsDirectional.only(
              start: 16.0 * indent,
              bottom: 12,
            ),
            child: Text(paragraph.text, textAlign: TextAlign.start),
          );
        },
      ),
    );
  }
}

class _LicensePackage {
  _LicensePackage(this.title, this.licenses);

  final String title;
  final List<LicenseEntry> licenses;

  late final List<LicenseParagraph> paragraphs = <LicenseParagraph>[
    for (final license in licenses) ...license.paragraphs,
  ];
}

String _formatLicenseTitle(String raw) {
  final title = raw.trim();
  final scheme = RegExp(r'^https?://', caseSensitive: false).firstMatch(title);
  if (scheme != null) {
    return title.substring(scheme.end).replaceFirst(RegExp(r'/+$'), '');
  }

  final words = title
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), ' ')
      .trim()
      .split(' ')
      .where((word) => word.isNotEmpty)
      .map((word) => word[0].toUpperCase() + word.substring(1))
      .join(' ');
  return words.isEmpty ? title : words;
}
