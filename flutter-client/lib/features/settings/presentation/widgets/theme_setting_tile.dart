import 'package:bullymap/core/theme/theme_controller.dart';
import 'package:material_ui/material_ui.dart';

class ThemeSettingTile extends StatelessWidget {
  // Constants
  static const Map<ThemeMode, String> _labels = {
    ThemeMode.system: 'System default',
    ThemeMode.light: 'Light',
    ThemeMode.dark: 'Dark',
  };

  const ThemeSettingTile({super.key});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.themeMode,
      builder: (context, themeMode, _) {
        return ListTile(
          leading: const Icon(Icons.brightness_6_outlined),
          title: const Text('Theme'),
          subtitle: Text(_labels[themeMode] ?? ''),
          trailing: DropdownButton<ThemeMode>(
            value: themeMode,
            underline: const SizedBox.shrink(),
            borderRadius: BorderRadius.circular(12),
            onChanged: (value) {
              if (value != null) ThemeController.setThemeMode(value);
            },
            items: ThemeMode.values
                .map(
                  (mode) => DropdownMenuItem(
                    value: mode,
                    child: Text(_labels[mode] ?? ''),
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }
}
