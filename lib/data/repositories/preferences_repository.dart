import 'package:shared_preferences/shared_preferences.dart';

class PreferencesRepository {
  static final PreferencesRepository instance = PreferencesRepository();

  static const _themeModeKey = 'theme_mode';
  static const _voiceLanguageKey = 'voice_language';
  static const _voiceIdKey = 'voice_id';

  Future<String?> loadThemeMode() async =>
      (await SharedPreferences.getInstance()).getString(_themeModeKey);

  Future<void> saveThemeMode(String themeMode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, themeMode);
  }

  Future<String?> loadVoiceLanguage() async =>
      (await SharedPreferences.getInstance()).getString(_voiceLanguageKey);

  Future<void> saveVoiceLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_voiceLanguageKey, language);
  }

  Future<String?> loadVoiceId() async =>
      (await SharedPreferences.getInstance()).getString(_voiceIdKey);

  Future<void> saveVoiceId(String voiceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_voiceIdKey, voiceId);
  }
}
