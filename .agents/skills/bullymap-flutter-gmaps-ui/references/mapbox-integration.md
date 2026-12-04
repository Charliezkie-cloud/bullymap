# Mapbox integration notes (mapbox_maps_flutter)

The plugin's API changes between major versions. Before using any call below, check the version in `pubspec.yaml` and verify names against that version's docs or by letting the analyzer confirm.

## Map widget

```dart
MapWidget(
  key: const ValueKey('main-map'),          // stable key: prevents recreation
  styleUri: isDark ? MapboxStyles.DARK : MapboxStyles.MAPBOX_STREETS,
  cameraOptions: CameraOptions(
    center: Point(coordinates: Position(123.8854, 10.3157)), // lng, lat
    zoom: 13,
  ),
  onMapCreated: _onMapCreated,
)
```

`Position` takes **longitude first**, then latitude. Swapping them puts the camera in the ocean.

Keep this widget out of any subtree that rebuilds on sheet drags or mode changes.

## Disable built-ins you replace

```dart
await map.compass.updateSettings(CompassSettings(enabled: false));
await map.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
```

Keep the Mapbox logo and attribution. Move them so overlays don't cover them:

```dart
await map.logo.updateSettings(LogoSettings(marginBottom: 90, marginLeft: 12));
await map.attribution.updateSettings(AttributionSettings(marginBottom: 90));
```

Removing or hiding them breaks Mapbox's terms of service.

## Location puck

```dart
await map.location.updateSettings(LocationComponentSettings(
  enabled: true,
  pulsingEnabled: true,
  puckBearingEnabled: true,
));
```

Request permission first (geolocator or permission_handler). Ask when the user taps my-location or starts navigation, not at launch. Handle denied, denied forever (open settings), and location services off.

## Camera

```dart
await map.flyTo(
  CameraOptions(
    center: Point(coordinates: Position(lng, lat)),
    zoom: 16,
    padding: MbxEdgeInsets(top: 0, left: 0, bottom: sheetPx, right: 0),
  ),
  MapAnimationOptions(duration: 800),
);
```

Padding shifts the visual center so the target sits in the uncovered part of the map. Prefer it over manually offsetting coordinates.

For route fit, compute bounds and use `map.cameraForCoordinates(...)`; check the exact signature in your version.

## Route line

Simple approach (fine for a handful of lines):

```dart
final manager = await map.annotations.createPolylineAnnotationManager();
await manager.create(PolylineAnnotationOptions(
  geometry: LineString(coordinates: points), // List<Position>
  lineColor: 0xFF4285F4,
  lineWidth: 6.0,
));
```

Create the manager once, store it, and call `deleteAll()` before drawing a new route. For alternates or long routes with many points, a GeoJSON source plus a line layer gives better performance and lets you style casing and traffic segments.

## Markers and POIs

- Under about 100 markers: `PointAnnotationManager` is fine.
- More than that: use a GeoJSON source with a symbol layer (and clustering). Creating annotations one by one is a common cause of lag on mid-range Android phones.
- Register images once (`style.addStyleImage`) instead of passing bytes per marker.

## Performance checklist

- Test in `--release` on a physical Android device. Debug builds and emulators are misleading.
- Don't rebuild `MapWidget`; keep overlay state separate.
- Avoid calling camera methods every frame during sheet drags; update padding when the sheet settles.
- Limit simultaneous annotation managers; reuse them.
- Offline: use `OfflineManager` / `TileStore` for regions the user visits often; size-limit downloads.

## Navigation notes

- The plugin does not provide the Mapbox Navigation SDK UI. Turn-by-turn in Flutter means: Directions API route + your own progress tracking (nearest-segment snapping, off-route detection, re-route) + your own banner and ETA widgets + TTS for voice.
- For background guidance: Android foreground service with a persistent notification; iOS "Location updates" background mode. Without both, guidance stops when the screen locks.
- Keep the screen awake during navigation (wakelock plugin).

## Platform setup reminders

- Secret download token (`MAPBOX_DOWNLOADS_TOKEN`) and public access token configured per Mapbox docs; keep the secret token out of git.
- Android: location permissions in the manifest. iOS: `NSLocationWhenInUseUsageDescription` (and Always variant if background navigation is used) in `Info.plist`.
