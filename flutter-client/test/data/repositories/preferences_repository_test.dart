import 'package:bullymap/data/repositories/preferences_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('returns null when nothing is saved', () async {
    final repository = PreferencesRepository.instance;

    expect(await repository.loadThemeMode(), isNull);
    expect(await repository.loadVoiceLanguage(), isNull);
    expect(await repository.loadVoiceId(), isNull);
  });

  test('saves and loads the theme mode', () async {
    final repository = PreferencesRepository.instance;

    await repository.saveThemeMode('dark');

    expect(await repository.loadThemeMode(), 'dark');
  });

  test('saves and loads the voice selection', () async {
    final repository = PreferencesRepository.instance;

    await repository.saveVoiceLanguage('english');
    await repository.saveVoiceId('david');

    expect(await repository.loadVoiceLanguage(), 'english');
    expect(await repository.loadVoiceId(), 'david');
  });
}
