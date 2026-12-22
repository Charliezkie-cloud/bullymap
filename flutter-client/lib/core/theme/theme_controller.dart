import 'dart:async';

import 'package:bullymap/data/repositories/preferences_repository.dart';
import 'package:material_ui/material_ui.dart';

class ThemeController {
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier(.system);

  static void toggleTheme(bool isDark) {
    setThemeMode(isDark ? .dark : .light);
  }

  static void setThemeMode(ThemeMode mode) {
    themeMode.value = mode;
    unawaited(_save(mode));
  }

  static Future<void> restore() async {
    try {
      final savedMode = await PreferencesRepository.instance.loadThemeMode();
      themeMode.value = ThemeMode.values.firstWhere(
        (mode) => mode.name == savedMode,
        orElse: () => ThemeMode.system,
      );
    } catch (e) {
      debugPrint('Theme load error: $e');
    }
  }

  static Future<void> _save(ThemeMode mode) async {
    try {
      await PreferencesRepository.instance.saveThemeMode(mode.name);
    } catch (e) {
      debugPrint('Theme save error: $e');
    }
  }
}