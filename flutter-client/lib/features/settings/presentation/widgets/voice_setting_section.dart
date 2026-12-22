import 'package:bullymap/core/services/voice_preferences.dart';
import 'package:material_ui/material_ui.dart';

class VoiceSettingSection extends StatelessWidget {
  // Constants
  static const Map<VoiceLanguage, String> _languageLabels = {
    VoiceLanguage.english: 'English',
    VoiceLanguage.tagalog: 'Tagalog',
    VoiceLanguage.cebuano: 'Cebuano',
  };

  const VoiceSettingSection({super.key});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        VoicePreferences.language,
        VoicePreferences.voiceId,
      ]),
      builder: (context, _) {
        final language = VoicePreferences.language.value;
        final characters = VoicePreferences.charactersFor(language);
        final selectedVoiceId = VoicePreferences.voiceId.value;

        return Column(
          children: [
            ListTile(
              leading: const Icon(Icons.record_voice_over_outlined),
              title: const Text('Voice language'),
              trailing: DropdownButton<VoiceLanguage>(
                value: language,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(12),
                onChanged: (value) {
                  if (value != null) VoicePreferences.selectLanguage(value);
                },
                items: VoiceLanguage.values
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Text(_languageLabels[value] ?? ''),
                      ),
                    )
                    .toList(),
              ),
            ),
            for (final character in characters)
              ListTile(
                contentPadding: const EdgeInsets.only(left: 72, right: 16),
                title: Text(character.name),
                trailing: character.id == selectedVoiceId
                    ? Icon(
                        Icons.check,
                        color: Theme.of(context).colorScheme.primary,
                      )
                    : null,
                onTap: () => VoicePreferences.selectVoice(character.id),
              ),
          ],
        );
      },
    );
  }
}
