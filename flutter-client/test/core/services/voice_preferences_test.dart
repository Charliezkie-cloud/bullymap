import 'package:bullymap/core/services/voice_preferences.dart';
import 'package:bullymap/data/repositories/preferences_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VoicePreferences.language.value = VoiceLanguage.cebuano;
    VoicePreferences.voiceId.value = VoicePreferences.defaultVoiceId;
  });

  test('defaults to Cebuano with Jam', () {
    expect(VoicePreferences.language.value, VoiceLanguage.cebuano);
    expect(VoicePreferences.voiceId.value, 'jam');
  });

  test('choosing English selects the first English voice', () {
    VoicePreferences.selectLanguage(VoiceLanguage.english);

    expect(VoicePreferences.language.value, VoiceLanguage.english);
    expect(VoicePreferences.voiceId.value, 'david');
  });

  test('choosing Tagalog selects Amari', () {
    VoicePreferences.selectVoice('david');

    VoicePreferences.selectLanguage(VoiceLanguage.tagalog);

    expect(VoicePreferences.language.value, VoiceLanguage.tagalog);
    expect(VoicePreferences.voiceId.value, 'amari');
    expect(
      VoicePreferences.charactersFor(VoiceLanguage.tagalog).single.name,
      'Amari (Female)',
    );
  });

  test('selecting a voice persists it', () async {
    VoicePreferences.selectLanguage(VoiceLanguage.cebuano);
    VoicePreferences.selectVoice('yas');
    await pumpEventQueue();

    expect(await PreferencesRepository.instance.loadVoiceId(), 'yas');
    expect(await PreferencesRepository.instance.loadVoiceLanguage(), 'cebuano');
  });

  test('restore reads the saved selection', () async {
    SharedPreferences.setMockInitialValues({
      'voice_language': 'english',
      'voice_id': 'yas',
    });

    await VoicePreferences.restore();

    expect(VoicePreferences.language.value, VoiceLanguage.english);
    expect(VoicePreferences.voiceId.value, 'yas');
  });

  test('restore falls back for unknown saved values', () async {
    SharedPreferences.setMockInitialValues({
      'voice_language': 'klingon',
      'voice_id': 'nobody',
    });

    await VoicePreferences.restore();

    expect(VoicePreferences.language.value, VoiceLanguage.cebuano);
    expect(VoicePreferences.voiceId.value, 'jam');
  });
}
