import 'package:bullymap/features/home/data/models/navigation_step.dart';
import 'package:bullymap/features/home/data/services/navigation_voice_service.dart';
import 'package:flutter_test/flutter_test.dart';

NavigationStep _step({String type = 'turn', String? modifier}) {
  return NavigationStep.fromJson({
    'distance': 120.0,
    'duration': 15.0,
    'maneuver': {
      'instruction': 'Proceed',
      'type': type,
      'modifier': modifier,
      'location': [123.8854, 10.3157],
    },
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => NavigationVoiceService.setVoice('david'));

  test('jam resolves Cebuano assets for every supported category', () async {
    NavigationVoiceService.setVoice('jam');

    expect(
      await NavigationVoiceService.pickAssetPath(_step(modifier: 'right')),
      startsWith('assets/audio/cebuano/jam/turn-right/'),
    );
    expect(
      await NavigationVoiceService.pickAssetPath(_step(modifier: 'left')),
      startsWith('assets/audio/cebuano/jam/turn-left/'),
    );
    expect(
      await NavigationVoiceService.pickAssetPath(_step(type: 'depart')),
      startsWith('assets/audio/cebuano/jam/go-straight/'),
    );
    expect(
      await NavigationVoiceService.pickAssetPath(_step(modifier: 'straight')),
      startsWith('assets/audio/cebuano/jam/go-straight/'),
    );
    expect(
      await NavigationVoiceService.pickAssetPath(_step(type: 'arrive')),
      startsWith('assets/audio/cebuano/jam/arrive/'),
    );
    expect(
      await NavigationVoiceService.pickCommentaryAsset(),
      startsWith('assets/audio/cebuano/jam/comments/'),
    );
    expect(
      await NavigationVoiceService.pickWrongTurnAsset('right'),
      startsWith('assets/audio/cebuano/jam/wrong-turn/'),
    );
  });

  test('david stays the default and has no straight assets', () async {
    NavigationVoiceService.setVoice('david');

    expect(
      await NavigationVoiceService.pickAssetPath(_step(modifier: 'right')),
      startsWith('assets/audio/english/david/turn_right/'),
    );
    expect(
      await NavigationVoiceService.pickAssetPath(_step(type: 'depart')),
      isNull,
    );
  });
}
