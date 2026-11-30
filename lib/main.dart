import "package:bullymap/app/app.dart";
import "package:bullymap/core/config/env.dart";
import "package:bullymap/features/home/controllers/map_style_controller.dart";
import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:mapbox_maps_flutter/mapbox_maps_flutter.dart";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (defaultTargetPlatform == .android || defaultTargetPlatform == .iOS) {
    if (Env.mapBoxAccessToken.isNotEmpty && Env.mapBoxAccessToken.startsWith("pk")) {
      MapboxOptions.setAccessToken(Env.mapBoxAccessToken);
    }
  }

  await MapStyleController.restore();

  runApp(const MainApp());
}