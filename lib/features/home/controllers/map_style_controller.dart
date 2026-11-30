import 'dart:async';

import 'package:bullymap/features/home/data/repositories/map_style_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

class MapStyleOption {
  final String label;
  final String? styleUri;
  final String previewAsset;

  const MapStyleOption({
    required this.label,
    required this.styleUri,
    required this.previewAsset,
  });
}

class MapStyleController {
  // `styleUri` stays null for Auto, so the app theme decides the style.
  static const List<MapStyleOption> styles = [
    MapStyleOption(
      label: 'Auto',
      styleUri: null,
      previewAsset: 'assets/images/map/map_style_preview_auto.svg',
    ),
    MapStyleOption(
      label: 'Standard',
      styleUri: MapboxStyles.STANDARD,
      previewAsset: 'assets/images/map/map_style_preview_standard.svg',
    ),
    MapStyleOption(
      label: 'Standard Satellite',
      styleUri: MapboxStyles.STANDARD_SATELLITE,
      previewAsset:
          'assets/images/map/map_style_preview_standard_satellite.svg',
    ),
    MapStyleOption(
      label: 'Streets',
      styleUri: MapboxStyles.MAPBOX_STREETS,
      previewAsset: 'assets/images/map/map_style_preview_streets.svg',
    ),
    MapStyleOption(
      label: 'Outdoors',
      styleUri: MapboxStyles.OUTDOORS,
      previewAsset: 'assets/images/map/map_style_preview_outdoors.svg',
    ),
    MapStyleOption(
      label: 'Light',
      styleUri: MapboxStyles.LIGHT,
      previewAsset: 'assets/images/map/map_style_preview_light.svg',
    ),
    MapStyleOption(
      label: 'Dark',
      styleUri: MapboxStyles.DARK,
      previewAsset: 'assets/images/map/map_style_preview_dark.svg',
    ),
    MapStyleOption(
      label: 'Satellite',
      styleUri: MapboxStyles.SATELLITE,
      previewAsset: 'assets/images/map/map_style_preview_satellite.svg',
    ),
    MapStyleOption(
      label: 'Satellite Streets',
      styleUri: MapboxStyles.SATELLITE_STREETS,
      previewAsset: 'assets/images/map/map_style_preview_satellite_streets.svg',
    ),
  ];

  static final ValueNotifier<String?> selectedStyleUri = ValueNotifier(null);

  static Future<void> restore() async {
    try {
      final savedStyleUri = await MapStyleRepository.instance.loadSelection();
      if (!styles.any((style) => style.styleUri == savedStyleUri)) return;
      selectedStyleUri.value = savedStyleUri;
    } catch (e) {
      debugPrint('Map style load error: $e');
    }
  }

  static void select(MapStyleOption option) {
    selectedStyleUri.value = option.styleUri;
    unawaited(_save(option.styleUri));
  }

  static Future<void> _save(String? styleUri) async {
    try {
      await MapStyleRepository.instance.saveSelection(styleUri);
    } catch (e) {
      debugPrint('Map style save error: $e');
    }
  }
}
