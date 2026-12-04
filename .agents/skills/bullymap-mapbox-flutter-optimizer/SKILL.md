---
name: bullymap-mapbox-flutter-optimizer
description: Audit and optimize Mapbox Maps usage (mapbox_maps_flutter) in a Flutter project. Use when the map is laggy, choppy, uses too much memory or battery, when adding many markers, location tracking, navigation, or offline maps, or when the user asks to check, review, audit or optimize Mapbox usage. Finds performance anti-patterns in the code, reports them by severity, and fixes them.
---

# Mapbox Flutter Optimizer

Audit how this project uses `mapbox_maps_flutter`, decide whether the usage is optimized, and fix what is not. Work from evidence in the code, never from assumptions.

## Ground rules

1. **Verify the API before using it.** The plugin's API changes between versions. Read the resolved version from `pubspec.lock`, then locate the package source via `.dart_tool/package_config.json` and grep it to confirm a class or method exists before you write code that calls it. If you cannot confirm it, say so and do not guess.
2. **Static analysis cannot prove a performance problem.** Label each finding `CONFIRMED` (the code clearly causes the cost) or `NEEDS MEASUREMENT` (plausible, depends on device or data).
3. **Do not change behavior silently.** Preserve visible features. Tell the user if a fix changes appearance (map style, marker look, clustering).
4. **One finding, one focused change.** Run `flutter analyze` after each fix. Do not reformat unrelated code.
5. **Respect the project architecture and state management.** Match existing patterns and file layout. Do not introduce a new state management package.
6. **Never put secret tokens in app code.** Only the public `pk.` access token belongs in the app. The secret `sk.` downloads token (`SDK_REGISTRY_TOKEN`) belongs in the environment or `gradle.properties`, not in version control.

## Workflow

### 1. Discover
Run these searches (ripgrep or Grep) and read every hit's surrounding code:

```
MapWidget                         # where and how the map is built
MapboxMap|onMapCreated            # controller handling
setCamera|flyTo|easeTo|cameraForCoordinates   # camera calls (check what triggers them)
PointAnnotationManager|CircleAnnotationManager|PolylineAnnotationManager|PolygonAnnotationManager
createMulti|\.create\(|deleteAll|\.update\(|\.delete\(
GeoJsonSource|addSource|addLayer|SymbolLayer|CircleLayer|LineLayer|updateGeoJSON
addStyleImage|rootBundle\.load|Uint8List        # marker images
getPositionStream|onPositionChanged|Geolocator  # location sources
setStyleImportConfigProperty|MapboxStyles|styleUri
TileStore|OfflineManager|loadStylePack|TileRegion|tileRegion
StreamSubscription|\.listen\(|dispose\(
BackdropFilter|ImageFilter|Opacity\(|ClipRRect|ShaderMask   # near the map
textureView|debugOptions|setMaxRequestsPerHost
jsonEncode|jsonDecode|compute\(|Isolate
```

Also record: resolved plugin version, Flutter version, minSdk/target, and whether `MapWidget` sits inside `IndexedStack`, `PageView`, `TabBarView` or a `Stack` with overlays.

### 2. Audit against the checklist
Rate each finding **P0** (very likely causes jank or leaks), **P1** (significant at scale), **P2** (minor or hygiene).

**A. Widget lifecycle**
- `MapWidget` rebuilt by a parent `setState`, provider/bloc rebuild, or location tick. (P0)
- `MapWidget` given a changing `key`, which recreates the whole map. (P0)
- Multiple live `MapWidget`s (e.g. in `IndexedStack`/tabs) or no keep-alive when switching tabs. (P1)
- Subscriptions, listeners or controllers not cancelled in `dispose`. (P0 leak)
- Map controller used after dispose without a `mounted` check. (P1)

**B. Camera and location**
- `setCamera`/`flyTo`/`easeTo` called on every GPS event with no throttle. (P0)
- GPS stream with no `distanceFilter` or accuracy tuned for the use case. (P1)
- Manual follow-camera logic where the viewport API (`FollowPuckViewportState`) or the location puck would do it natively. (P1)
- Heavy work or `setState` inside camera-change listeners instead of `onMapIdleListener` or a debounce. (P0)

**C. Markers, shapes and data**
- Annotation manager used for more than about 100 items, or items created in a loop with one `create` per item. (P0 at scale)
- Full delete-and-recreate of all annotations on each update instead of diffing or updating a source. (P0)
- Marker image bytes decoded from assets on every update instead of loaded once and cached or registered with `addStyleImage`. (P0)
- Large point sets without a GeoJSON source and layers, and without clustering. (P0 at 1k+)
- Layers or sources added before the style has loaded, or re-added on every rebuild. (P1)
- Per-marker tap listeners instead of one `queryRenderedFeatures` or interaction handler. (P2)

**D. Style and rendering**
- Standard style with 3D objects, landmarks and shadows when the app does not need them. (P0 on mid-range Android; NEEDS MEASUREMENT)
- Terrain, globe projection, high pitch, fill-extrusion or a 3D puck when not needed. (P1)
- Flutter widgets with blur, opacity, clip or large shadows layered over the map platform view. (P1)
- `debugOptions` or tile borders left enabled. (P2)
- Android view mode (`textureView`) never evaluated. (NEEDS MEASUREMENT, do not change blindly)
- Use of APIs deprecated in the installed version. (P2)

**E. Network and offline**
- `TileStore` or offline manager created repeatedly instead of once and reused. (P1)
- Region downloads with unbounded zoom range or geometry, or running while the user pans. (P0 for jank)
- No disk quota or cache policy, no check for an existing region before re-downloading. (P1)
- Downloads not cancellable or not restricted to Wi-Fi/idle. (P2)

**F. Dart-side cost**
- Large `jsonEncode`/`jsonDecode`, polyline decoding or route processing on the UI isolate. (P0 when over about 1k points)
- Rebuilding a full FeatureCollection to move one feature. (P1)
- Many sequential awaited platform-channel calls in a loop (each crosses the Flutter-native bridge). Batch them. (P1)

### 3. Report before editing
Output a table sorted by severity:

| # | Sev | Status | File:line | Problem | Fix | Risk |
|---|-----|--------|-----------|---------|-----|------|

End with a one-line verdict: **Optimized**, **Mostly optimized (minor items)**, or **Not optimized (P0 items present)**.

### 4. Fix
Fixes are split into two tiers:

- **Safe tier (apply directly):** disposal and subscription cleanup, camera throttling, image caching, `createMulti` batching, moving work to `compute`, isolating `MapWidget` from rebuilds, stable keys, removing debug flags, hoisting one-time setup.
- **Structural tier (propose first, apply only after the user agrees):** migrating annotations to a GeoJSON source with layers and clustering, changing map style or style config, changing the Android view mode, changing offline region or TileStore policy, replacing manual camera follow with viewport state.

For structural changes, show a short plan: what changes, which files, what the user will see differently, how to roll back.

Reference patterns (confirm each API against the installed version first):

```dart
// Throttle camera updates from a location stream
DateTime _lastCam = DateTime.fromMillisecondsSinceEpoch(0);
void _onLocation(Position p) {
  final now = DateTime.now();
  if (now.difference(_lastCam) < const Duration(seconds: 1)) return;
  _lastCam = now;
  _map?.easeTo(CameraOptions(center: Point(coordinates: Position(p.longitude, p.latitude))),
      MapAnimationOptions(duration: 800));
}
```

```dart
// Reduce Standard-style cost (only if 3D is not required)
await map.style.setStyleImportConfigProperty('basemap', 'show3dObjects', false);
```

```dart
// Many points: one clustered source plus layers, updated in place
await map.style.addSource(GeoJsonSource(
  id: 'places', data: featureCollectionJson,
  cluster: true, clusterRadius: 50, clusterMaxZoom: 14));
// add: cluster CircleLayer, cluster-count SymbolLayer, unclustered SymbolLayer
// register marker icons once via addStyleImage, then update with source.updateGeoJSON(...)
```

```dart
// Keep the map out of parent rebuilds
class MapScreen extends StatefulWidget { /* ... */ }
class _MapScreenState extends State<MapScreen> with AutomaticKeepAliveClientMixin {
  @override bool get wantKeepAlive => true;
  @override Widget build(BuildContext context) {
    super.build(context);
    return MapWidget(key: const ValueKey('main-map'), onMapCreated: _onMapCreated);
  }
}
```

### 5. Verify
- Run `dart format` on touched files and `flutter analyze`. Fix any new warnings.
- Do not claim a performance improvement you did not measure. Give the user this protocol and ask for the numbers:
  1. `flutter run --profile` on a physical mid-range Android device (release builds hide the frame timeline).
  2. DevTools > Performance: record panning and, if relevant, location updates and navigation for about 30 seconds. Note frames over 16 ms on the UI and raster threads, and memory at the start and end.
  3. Optional: the plugin's experimental `startPerformanceStatisticsCollection` and `MapRecorder` APIs, if present in the installed version.
  4. Repeat after the fixes and compare.

### 6. Final summary
Keep it short: verdict, what was changed (file and one-line reason each), what was proposed but not applied, what still needs measurement, and any new technical debt or risk you noticed (for example: no clustering plan for 1k+ markers, offline downloads competing with rendering).

## Anti-goals
- Do not rewrite working features "for cleanliness".
- Do not add dependencies unless the user approves.
- Do not run or modify native Android/iOS build files unless a finding requires it, and say so first.
- Do not recommend a fix you cannot map to a specific file and line in this project.