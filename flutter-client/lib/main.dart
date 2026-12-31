import "package:bullymap/app/app.dart";
import "package:bullymap/core/auth/auth_session.dart";
import "package:bullymap/core/config/env.dart";
import "package:bullymap/core/services/voice_preferences.dart";
import "package:bullymap/core/theme/theme_controller.dart";
import "package:bullymap/data/repositories/profile_repository.dart";
import "package:bullymap/data/services/user_places_sync_service.dart";
import "package:bullymap/features/home/controllers/map_style_controller.dart";
import "package:bullymap/features/home/data/services/navigation_voice_service.dart";
import "package:flutter/foundation.dart";
import "package:material_ui/material_ui.dart";
import "package:mapbox_maps_flutter/mapbox_maps_flutter.dart";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (defaultTargetPlatform == .android || defaultTargetPlatform == .iOS) {
    if (Env.mapBoxAccessToken.isNotEmpty && Env.mapBoxAccessToken.startsWith("pk")) {
      MapboxOptions.setAccessToken(Env.mapBoxAccessToken);
    }
  }

  await MapStyleController.restore();
  await ThemeController.restore();
  await VoicePreferences.restore();
  AuthSession.instance.onSignedOut =
      ProfileRepository.instance.clearLocalAccountData;
  await AuthSession.instance.restore();
  UserPlacesSyncService.instance.start();

  NavigationVoiceService.setVoice(VoicePreferences.voiceId.value);
  VoicePreferences.voiceId.addListener(
    () => NavigationVoiceService.setVoice(VoicePreferences.voiceId.value),
  );

  runApp(const MainApp());
}