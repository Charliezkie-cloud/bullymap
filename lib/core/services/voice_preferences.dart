import 'dart:async';

import 'package:bullymap/data/repositories/preferences_repository.dart';
import 'package:flutter/foundation.dart';

enum VoiceLanguage { english, tagalog, cebuano }

class VoiceCharacter {
  final String id;
  final String name;

  const VoiceCharacter({required this.id, required this.name});
}

class VoicePreferences {
  // Constants
  static const defaultLanguage = VoiceLanguage.english;
  static const defaultVoiceId = 'david';

  // Tagalog has no recorded lines yet, so it lists no characters.
  static const Map<VoiceLanguage, List<VoiceCharacter>> _characters = {
    VoiceLanguage.english: [
      VoiceCharacter(id: 'david', name: 'David (Male)'),
      VoiceCharacter(id: 'yas', name: 'Yas (Female)'),
    ],
    VoiceLanguage.tagalog: <VoiceCharacter>[],
    VoiceLanguage.cebuano: [
      VoiceCharacter(id: 'jam', name: 'Jam (Female)')
    ],
  };

  // Notifiers
  static final ValueNotifier<VoiceLanguage> language = ValueNotifier(
    defaultLanguage,
  );
  static final ValueNotifier<String> voiceId = ValueNotifier(defaultVoiceId);

  // Methods
  static List<VoiceCharacter> charactersFor(VoiceLanguage value) =>
      _characters[value] ?? const <VoiceCharacter>[];

  static Future<void> restore() async {
    try {
      final savedLanguage = await PreferencesRepository.instance
          .loadVoiceLanguage();
      final savedVoiceId = await PreferencesRepository.instance.loadVoiceId();

      language.value = VoiceLanguage.values.firstWhere(
        (value) => value.name == savedLanguage,
        orElse: () => defaultLanguage,
      );

      final isKnownVoice = _characters.values.any(
        (characters) =>
            characters.any((character) => character.id == savedVoiceId),
      );
      voiceId.value = isKnownVoice ? savedVoiceId! : defaultVoiceId;
    } catch (e) {
      debugPrint('Voice preferences load error: $e');
      language.value = defaultLanguage;
      voiceId.value = defaultVoiceId;
    }
  }

  static void selectLanguage(VoiceLanguage value) {
    language.value = value;
    unawaited(_saveLanguage(value));

    final characters = charactersFor(value);
    if (characters.isEmpty) return;
    selectVoice(characters.first.id);
  }

  static void selectVoice(String id) {
    voiceId.value = id;
    unawaited(_saveVoice(id));
  }

  static Future<void> _saveLanguage(VoiceLanguage value) async {
    try {
      await PreferencesRepository.instance.saveVoiceLanguage(value.name);
    } catch (e) {
      debugPrint('Voice language save error: $e');
    }
  }

  static Future<void> _saveVoice(String id) async {
    try {
      await PreferencesRepository.instance.saveVoiceId(id);
    } catch (e) {
      debugPrint('Voice save error: $e');
    }
  }
}
