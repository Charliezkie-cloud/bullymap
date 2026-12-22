import 'package:bullymap/core/theme/theme_controller.dart';
import 'package:bullymap/data/repositories/preferences_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeController.themeMode.value = ThemeMode.system;
  });

  test('setThemeMode updates the notifier and persists the choice', () async {
    ThemeController.setThemeMode(ThemeMode.dark);

    expect(ThemeController.themeMode.value, ThemeMode.dark);
    await pumpEventQueue();
    expect(await PreferencesRepository.instance.loadThemeMode(), 'dark');
  });

  test('restore applies the saved mode', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'light'});

    await ThemeController.restore();

    expect(ThemeController.themeMode.value, ThemeMode.light);
  });

  test('restore falls back to system for an unknown value', () async {
    ThemeController.themeMode.value = ThemeMode.dark;
    SharedPreferences.setMockInitialValues({'theme_mode': 'sepia'});

    await ThemeController.restore();

    expect(ThemeController.themeMode.value, ThemeMode.system);
  });
}
