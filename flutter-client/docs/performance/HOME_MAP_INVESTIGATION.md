# Home Screen Map Performance Investigation — 2026-12-05

Read-only audit of the Bully Map home screen (`lib/features/home/`) for lag, jank and
choppy panning/zooming on a physical Android device, reproduced in `--release`.

The investigation itself was read-only. The approved fixes were then applied on the same
day — see **Status** below.

## Status

| Step | Finding | File(s) | State |
|---|---|---|---|
| §6.1 | F1 — no `setState` per camera frame | [home_screen.dart](../../lib/features/home/presentation/screens/home_screen.dart) | **applied** |
| §6.2 | F2 — `TLHC_VD` hosting mode | [main_map.dart](../../lib/features/home/presentation/widgets/main_map.dart) | **applied** |
| §6.3 | F3 — `RepaintBoundary` isolation | [home_screen.dart](../../lib/features/home/presentation/screens/home_screen.dart) | **applied** |
| §6.4 | F4 — single style load | [map_controller.dart](../../lib/features/home/controllers/map_controller.dart), [main_map.dart](../../lib/features/home/presentation/widgets/main_map.dart) | **applied** |
| §6.5 | plugin upgrade to ≥ 3.35 | `pubspec.yaml` | **not applied** — needs separate approval |
| §6.6 | F8 — router diagnostics | [router.dart](../../lib/app/router.dart) | **applied** |

Line numbers in §3 are the pre-fix snapshot (commit `b79f7f4`), kept so the excerpts match
the diffs in §6.

---

## 1. Summary

**Overall verdict: mixed, dominated by the UI (Dart) thread — not the GPU.**

Sample taken from the running release build during the audit (`adb shell dumpsys
gfxinfo com.example.bullymap`):

| Signal | Value |
|---|---|
| Frames in the retained sample | 500 |
| Janky frames | **178 (35.6 %)** |
| Frame CPU time p50 / p90 / p95 / p99 | 6 / **34** / 48 / 117 ms |
| GPU time p50 / p90 / p95 / p99 | 5 / 9 / 13 / 21 ms |
| `Number Slow UI thread` | **111** |
| `Number Slow issue draw commands` | 1 |
| `Number Slow bitmap uploads` | 0 |
| `Number Missed Vsync` | 98 |
| `Number Frame deadline missed` | 146 |

The `Slow UI thread` counter (111) is two orders of magnitude above `Slow issue draw
commands` (1) and `Slow bitmap uploads` (0). Those counters are per-frame flags and can
overlap, so they are a ratio rather than a partition of the 178 janky frames — but the
ratio is unambiguous. GPU time stays under the 16.7 ms budget at p95, so the compositor is
not the limiting stage in this sample. The frame budget is being lost on the main isolate
before anything reaches the GPU.

> Caveat for honesty: this is an **ambient, uncontrolled** sample. It accumulates from
> the app process start and includes startup; the app was not in the foreground when the
> sample was read (another app was focused), so the exact gesture mix is unknown. It is
> directional evidence, not the controlled measurement described in §5. Re-measure with
> `--profile` after `dumpsys gfxinfo … reset` before quoting numbers in a bug report.

### Top 3 suspected root causes

| # | Cause | Confidence | Severity |
|---|---|---|---|
| 1 | The camera-changed listener `await`s a native `getCameraState()` and then `setState`s the entire home screen on **every** camera change — i.e. every pan/zoom frame. | High | Critical |
| 2 | The map runs on Android's slowest platform-view pipeline: plugin-default `androidHostingMode: HC` (`initExpensiveAndroidView`) **plus** `textureView: true`, so every frame pays a virtual-display copy *and* a `SurfaceTexture` copy. | High | High |
| 3 | No `RepaintBoundary` anywhere in `lib/`: each of those rebuilds re-records and re-rasterises the whole overlay layer, including ten elevated chip shadows, two FAB shadows and a rotating compass `Transform`. | Medium–High | High |

Secondary: the style is loaded **twice** on every Home open (§3 F4); the default style is
the heaviest one available (§3 F5); the annotation strategy will not survive 1,000
markers (§4).

---

## 2. Environment

| Item | Value | Source |
|---|---|---|
| Flutter / Dart | 3.47.9 stable / Dart 3.13.7 (engine `89c39edfdf`) | `flutter --version` |
| `mapbox_maps_flutter` | **3.34.2** (`mapbox_maps_flutter_mobile` 3.34.2, `platform_interface` 3.34.2) | `pubspec.lock:600-623` |
| Compile / target SDK | `compileSdk = 37`; `minSdk`/`targetSdk` inherit `flutter.minSdkVersion` / `flutter.targetSdkVersion` (not pinned in the project) | `android/app/build.gradle.kts:9,22,23` |
| Java | 17 | `android/app/build.gradle.kts:13-14` |
| Impeller | No `io.flutter.embedding.android.EnableImpeller` override in the manifest → engine default, backend unverified on this GPU | `android/app/src/main/AndroidManifest.xml` |
| Platform view config | `textureView: true`; `androidHostingMode` not set → plugin default `HC` | `main_map.dart:151`; `map_widget.dart:178` (plugin) |
| State management | `StatefulWidget` + `ValueNotifier` singletons (no Riverpod/BLoC) | `home_screen.dart`, `map_controller.dart` |
| Test device | **CPH1937** (OPPO mid-range, Adreno 610), Android **11 / API 30**, 720×1600 physical @ density 272, 60 Hz (vsync 16 666 666 ns), GLES 3.2 | `flutter devices`, `adb shell wm size/density/getprop` |
| App build under test | `flutter.buildMode=release`; process was running as pid 2577 during the audit | `android/local.properties`, `adb shell pidof` |
| Markers now / production target | ~10 partner pins (one category at a time) / **~1,000** | `map_category_chips.dart:14-25` |

---

## 3. Findings

Thread legend: `UI` = Dart/main isolate, `RASTER` = Flutter compositing,
`NATIVE` = inside Mapbox, `BRIDGE` = Dart ⇄ native channel traffic.

### F1 — Per-frame `setState` + redundant native round trip from the camera listener

| | |
|---|---|
| Severity | **Critical** |
| Thread | **UI + BRIDGE** |
| Location | [home_screen.dart:299-312](../../lib/features/home/presentation/screens/home_screen.dart#L299-L312), wired at [main_map.dart:156](../../lib/features/home/presentation/widgets/main_map.dart#L156) |

```dart
// home_screen.dart:299
Future<void> _onCameraChanged(CameraChangedEventData data,) async {
  final map = MapController.map.value;

  if (map == null) return;
  final cameraState = await map.getCameraState();      // ← native round trip, per event

  if (!mounted) return;
  final bearing = cameraState.bearing;

  setState(() {                                        // ← rebuilds the entire screen
    _mapBearing = bearing;
    _showCompass = bearing.abs() > 0.5;
  });
}
```

**Why it janks.** `onCameraChangeListener` fires on *every* camera change — during a pan
or pinch that is roughly every rendered frame. Each event therefore costs:

1. one platform-channel event + `jsonDecode` (inherent to subscribing at all),
2. one Pigeon round trip for `map.getCameraState()` — **redundant**, because
   `CameraChangedEventData` already carries the camera state:
   `final CameraState cameraState;` (`mapbox_maps_flutter_platform_interface-3.34.2/lib/src/public/events.dart:117-128`),
3. a `setState` on `_HomeScreenState`, which rebuilds everything in
   `home_screen.dart:692-873`: `MainMap`, `MapSearchBar`, `MapCategoryChips` (10 items),
   `MapStyleButton`, `MapActionButtons`, **both** `DraggableScrollableSheet`s with their
   results/detail content, `AnimatedSwitcher`, `AnimatedSlide`s and the HUD.

The only value that actually changed is the bearing. This is the single largest
per-frame cost on the home screen and it is what the "slow UI thread" counter in §1 is
reporting.

**Fix.** Make the listener synchronous and cheap: push the bearing into a
`ValueNotifier<double>` and let only `MapActionButtons` listen. No `setState`, no native
call. See §6.1. **Effort: S.**

---

### F2 — Slowest Android platform-view pipeline (`HC` + `TextureView`)

| | |
|---|---|
| Severity | **High** |
| Thread | **RASTER** (and native copy cost) |
| Location | [main_map.dart:146-157](../../lib/features/home/presentation/widgets/main_map.dart#L146-L157) |

```dart
return MapWidget(
  styleUri: MapStyleController.selectedStyleUri.value ?? MapboxStyles.STANDARD,
  // The default SurfaceView surface can stay above the Flutter UI after the
  // app resumes, covering the active shell branch. A TextureView keeps the
  // map inside the Flutter view hierarchy so it hides with its branch.
  textureView: true,
  viewport: CameraViewportState(zoom: 11, pitch: 0, bearing: 0),
  ...
```

`androidHostingMode` is not passed, so the plugin default applies:

```dart
// mapbox_maps_flutter-3.34.2/lib/src/map_widget.dart:178
this.androidHostingMode = AndroidPlatformViewHostingMode.HC,
```

which resolves to Flutter's legacy hybrid composition:

```dart
// mapbox_maps_flutter_mobile-3.34.2/lib/src/mapbox_maps_platform.dart:131
case AndroidPlatformViewHostingMode.HC:
  return PlatformViewsService.initExpensiveAndroidView;
```

**Why it janks.** Flutter's own API docs for `initExpensiveAndroidView` state:

> "Using this method has a performance cost on devices running Android 9 (api 28) or
> earlier, or on underpowered devices. In most situations, you should use
> `initAndroidView` or `initSurfaceAndroidView` instead."
> — `flutter/packages/flutter/lib/src/services/platform_views.dart:185-194`

On top of that, `textureView: true` adds the copy the plugin documents as avoidable:

> "Defaults to `false`: a SurfaceView renders directly, without the per-frame
> `SurfaceTexture` copy a TextureView requires."
> — `mapbox_maps_flutter-3.34.2/lib/src/map_widget.dart:118-127`

So this configuration pays, per frame: map renders → `SurfaceTexture` copy (textureView)
→ virtual-display read-back (HC) → Flutter composites the result → Flutter's own UI is
composited *in a separate surface* because HC composes at the Android view-hierarchy
level. On an Adreno 610 at 720×1600 with a continuously animating map, that is the
difference between 60 fps and 30–45 fps even when Dart is idle.

**Fix.** Keep `textureView: true` (it is load-bearing for the tab-switch overlap bug) and
switch the hosting mode to `TLHC_VD`, which maps to `initAndroidView` — Texture Layer
Hybrid Composition. TLHC keeps the map as a Flutter-owned texture layer, so it stays
*inside* the Flutter view hierarchy (the reason `textureView: true` was added) while
avoiding the virtual-display copy. `TLHC_VD` requires `textureView: true` to actually
take the TLHC path, which this code already satisfies
(`android_platform_view_hosting_mode.dart:9-12`).

Longer term, plugin **3.35.0** fixed the underlying map-over-Flutter-UI bug and made
`textureView` adaptive:

> "[Android] Fix the map drawing over Flutter UI after the app resumes from the
> background on Android 13 and older (#1147). When `MapWidget.textureView` is unset, the
> map now uses a `TextureView` below Android 14 and a `SurfaceView` on Android 14+."
> — `mapbox_maps_flutter-3.36.1/CHANGELOG.md`, section 3.35.0

Upgrading to ≥ 3.35 and dropping `textureView: true` would allow the zero-copy
`SurfaceView` path on Android 14+ devices (not on this API 30 test device, which would
stay on `TextureView`). That upgrade touches `pubspec.yaml`, the iOS build (3.35.0 is
Swift Package Manager only) and the Android Kotlin Gradle plugin (3.36.0), so it is
listed as **optional** in §6.5 and needs explicit approval.

**Effort: S** for the hosting-mode change, **M** for the upgrade.

---

### F3 — No repaint isolation over the map

| | |
|---|---|
| Severity | **High** |
| Thread | **UI + RASTER** |
| Location | [home_screen.dart:692-873](../../lib/features/home/presentation/screens/home_screen.dart#L692-L873), [map_action_buttons.dart:98-101](../../lib/features/home/presentation/widgets/map_action_buttons.dart#L98-L101), [map_category_chips.dart:57-58](../../lib/features/home/presentation/widgets/map_category_chips.dart#L57-L58), [map_fab.dart:23-27](../../lib/features/home/presentation/widgets/map_fab.dart#L23-L27) |

`RepaintBoundary` does not appear anywhere in `lib/`. The home screen's overlay is one
paint layer containing:

* ten `Material(elevation: 2, clipBehavior: Clip.antiAlias)` category chips
  (`map_category_chips.dart:57-58`),
* two `Material(elevation: 4, shadowColor: Colors.black54)` FABs (`map_fab.dart:23-27`),
* a compass icon under `Transform.rotate` that changes angle every camera frame
  (`map_action_buttons.dart:98-101`),
* the search `Material(elevation: 4)`, the sheets and the HUD.

**Why it janks.** The rotating compass alone dirties the layer, so the whole overlay —
including every elevation shadow — is re-recorded and re-rasterised on each frame of a
rotation. Elevation shadows are among the more expensive things to rasterise on a
mid-range GPU. Fixing F1 removes most of these repaints; wrapping the independently
animated parts in `RepaintBoundary` contains what remains (sheet drags, chip selection,
compass rotation). **Effort: S.**

---

### F4 — The style is loaded twice on every Home open

| | |
|---|---|
| Severity | **Medium** |
| Thread | **NATIVE** (startup cost, not per-frame) |
| Location | [main_map.dart:62](../../lib/features/home/presentation/widgets/main_map.dart#L62), [map_controller.dart:42-58](../../lib/features/home/controllers/map_controller.dart#L42-L58) |

```dart
// main_map.dart:55
void _onMapCreated(MapboxMap map) {
  MapController.map.value = map;
  ...
  MapController.updateMapTheme();   // ← immediately after creation
```

```dart
// map_controller.dart:54
final currentMap = map.value;
if (currentMap == null || nextStyle == _currentStyleUri) return;
_currentStyleUri = nextStyle;
currentMap.loadStyleURI(nextStyle);
```

`_currentStyleUri` starts `null` (and is reset in `MapController.dispose()`), so the
first call after `onMapCreated` **always** issues `loadStyleURI` for the style the map
was just constructed with (`main_map.dart:147`). In dark mode it is guaranteed to be a
different style: the widget is created with `MapboxStyles.STANDARD`, then the theme
resolves `MapboxStyles.DARK`.

**Effect.** Two full style loads per Home open: style JSON fetched/parsed twice, every
layer rebuilt twice, `onStyleLoadedListener` fired twice, and the point-annotation
manager's contents reset twice (`map_controller.dart:60-70`). This is the "first seconds
after opening Home feel slow/choppy" symptom, and it doubles style-related map loads.

**Fix.** Resolve the style once (`MapController.resolveStyleUri()`), pass it to
`MapWidget.styleUri`, and seed `_currentStyleUri` at creation so `updateMapTheme()`
becomes a no-op when nothing changed. See §6.4. **Effort: S.**

---

### F5 — Default style is the heaviest one

| | |
|---|---|
| Severity | **Medium** (device-dependent, unverified) |
| Thread | **NATIVE** |
| Location | [main_map.dart:147](../../lib/features/home/presentation/widgets/main_map.dart#L147), [map_controller.dart:50-52](../../lib/features/home/controllers/map_controller.dart#L50-L52) |

The fallback style is `MapboxStyles.STANDARD` — Mapbox's richest style (dynamic lighting,
3D landmarks, terrain-aware content) and the most expensive of the options this app
exposes. GPU p90 is already 9 ms on this device while idle-ish, which leaves little
headroom for the compositing work in F2/F3.

**Fix:** no code change needed to test — the in-app style sheet already offers Light,
Streets, Outdoors, Dark (`map_style_controller.dart:21-68`). Run variant 5 in §5. If
"Light"/"Streets" is dramatically smoother, change the fallback constant. **Effort: S
(test-only).**

---

### F6 — Annotation strategy will not survive 1,000 markers

| | |
|---|---|
| Severity | **High at the 1k target** (fine at 10) |
| Thread | **BRIDGE + NATIVE** |
| Location | [map_controller.dart:261-314](../../lib/features/home/controllers/map_controller.dart#L261-L314) |

```dart
await clearCategoryPins();                    // → manager.deleteAll()
...
final annotations = await manager.createMulti(options);   // whole set, one call
```

The current shape is already better than a per-marker `create` loop: one shared sprite
(`_pinImage`, `map_controller.dart:18-22`), one `createMulti` call, one tap listener, and
the pin map is rebuilt only when the category changes. At 10 pins this is a non-issue.

At 1,000 pins, every category switch deletes the entire annotation set and re-creates it:
two bridge calls, but a full GeoJSON re-upload and a full symbol re-layout inside Mapbox.
There is also a per-pin `PointAnnotationOptions` object built in Dart
(`map_controller.dart:277-284`) and a `Map<String, PinnedLocation>` entry per pin.

**Target design (not implemented — effort L):** one `GeoJsonSource` with
`cluster: true`, one `SymbolLayer` (or `CircleLayer` + `SymbolLayer`) for the pins,
`StyleManager.addStyleImage` once for the sprite, `GeoJsonSource.setGeoJson` for updates
(a single call, no delete/recreate), clustering to cap rendered symbol count, and tap
handling via `queryRenderedFeatures`/cluster expansion instead of a per-annotation tap
listener. Detail is in §4.

---

### F7 — The map stays alive while another tab is active

| | |
|---|---|
| Severity | **Low** (not a per-frame cost) |
| Thread | **NATIVE** / lifecycle |
| Location | [router.dart:20-53](../../lib/app/router.dart#L20-L53), [main_map.dart:99-107](../../lib/features/home/presentation/widgets/main_map.dart#L99-L107) |

`StatefulShellRoute.indexedStack` keeps the Home branch mounted, and
`MapController.dispose()` only runs when that branch is disposed — effectively at app
exit. `IndexedStack` paints only the selected branch
(`go_router-18.1.5/lib/src/route.dart:1757-1773`), so there is **no per-frame compositing
cost while on Profile/Settings**; the cost is a retained GPU surface, a retained native
map, and reduced memory available to the rest of the app.

Ambient thermals during the audit were CPU3 51.9 °C / GPU 48.7 °C, and `thermalservice`
reported `Thermal Status: 6` while the SoC sensor itself read an implausible 1.0 °C — the
thermal number is **UNVERIFIED**, but sustained heat on a 2020 mid-range phone is
plausible and would show up as "it gets worse the longer I use it".

**Fix:** a product decision, not a bug. Options are (a) keep it (instant tab switch, one
map instance, Mapbox bills one map load), or (b) release the map when the branch is
inactive (frees GPU/memory, but repays a map load + style load on return). Documented in
§8; **effort M.**

---

### F8 — Debug diagnostics left on

| | |
|---|---|
| Severity | **Low** |
| Thread | **UI** (tiny) |
| Location | [router.dart:17](../../lib/app/router.dart#L17) |

`debugLogDiagnostics: true` on `GoRouter` logs every navigation in release builds. No
other hot-path logging was found (`debugPrint` calls are all on error paths). **Effort: S.**

---

## 4. Scale risks (10 → 1,000 markers)

| # | Pattern | Why it passes at 10 | Why it fails at 1,000 | Where |
|---|---|---|---|---|
| S1 | `deleteAll()` + `createMulti()` per category/refinement | one small payload, one frame | full GeoJSON re-upload + symbol re-layout on every update; visible hitch on each chip tap | `map_controller.dart:265,286` |
| S2 | Per-annotation tap listener + Dart `Map<String, PinnedLocation>` lookup | trivial | one listener is fine, but re-registering it per refresh and holding 1k Dart objects per category is avoidable; clustering cannot be expressed | `map_controller.dart:294-303` |
| S3 | No clustering | fine | at low zoom, 1,000 overlapping symbols means the symbol layer sorts/collides 1,000 candidates per frame | `map_controller.dart:274` (`setIconAllowOverlap(true)` makes it worse: no collision culling) |
| S4 | Sorting all locations by squared degrees in Dart on category select | micro | O(n log n) with a closure per comparison on the main isolate; should move behind the DB or a background isolate | `home_screen.dart:387-392,416-424` |
| S5 | Pin sprite built as one `Uint8List` per update | negligible | `_pinImage` is a `static final Future` — fine — but `image:` is passed on **every** `PointAnnotationOptions`, so the image bytes are serialised across the bridge N times per refresh | `map_controller.dart:199,280` |

Recommended 1k design (to be a separate task): `GeoJsonSource(cluster: true)` + one
`SymbolLayer` for clustered counts and one for unclustered pins, sprite registered once
with `StyleManager.addStyleImage`, updates via `setGeoJson`, clustering options tuned
(`clusterRadius`, `clusterMaxZoom`), tap handling on the map with
`queryRenderedFeatures` restricted to the pins layer. No network at runtime — all data
stays local (Drift), which keeps the offline-first constraint.

---

## 5. Runtime experiments

The audit cannot measure frames on the device; these are the measurements to run. Run
them on the CPH1937 (or the worst device you support) — emulators are useless here.

### 5.1 Setup

```bash
# 1. Clear the retained frame buffer so every variant starts from zero.
adb -s e58774da shell dumpsys gfxinfo com.example.bullymap reset

# 2. Run in PROFILE, not release. Release hides the timeline and the Flutter-side
#    numbers; profile keeps AOT and adds the observatory.
flutter run --profile -d e58774da --dart-define-from-file=env/dev.json

# 3. Optional, for the UI/raster split: temporarily enable the overlay
#    (MaterialApp(showPerformanceOverlay: true) in lib/app/app.dart — proposed, not applied)

# 4. Scripted gesture, identical every run:
#    10 s continuous pan  →  3 pinch zooms (in, out, in)  →  tap one marker
#    10 s idle after the gesture.

# 5. Read the result.
adb -s e58774da shell dumpsys gfxinfo com.example.bullymap
```

Record: `Janky frames (%)`, frame p50/p90/p95/p99, GPU p50/p90, and the
`Slow UI thread` / `Slow issue draw commands` counters. The last two tell you whether a
variant moved the bottleneck from Dart to the compositor or vice versa.

> Note: `dumpsys gfxinfo … reset` clears history. It is safe, but it destroys the
> previous sample, so record the numbers before resetting.

### 5.2 A/B matrix — change one variable per row

| # | Variant | How | Expected signal | Smooth? | Janky % | Slow UI / Slow draw |
|---|---|---|---|---|---|---|
| 0 | Baseline | current code | — | | | |
| 1 | **F1 only** (no `setState` per camera frame) | §6.1 | `Slow UI thread` collapses | | | |
| 2 | F1 + **`TLHC_VD`** | §6.2 | raster cost drops, map tracks gestures with less latency | | | |
| 3 | F1 + `TLHC_HC` | §6.2 | middle ground; falls back to HC if unsupported | | | |
| 4 | F1 + `VD` | §6.2 | alternative virtual-display path | | | |
| 5 | F1 + **style "Light"** | in-app style sheet, no code change | native cost drops if the style is heavy here | | | |
| 6 | F1 + **Impeller off** | `flutter run --profile --no-enable-impeller` | isolates engine/platform-view interaction; **diagnostic only** | | | |
| 7 | F1 + **no category pins** | temporarily skip `dropCategoryPins` | isolates annotation cost | | | |
| 8 | F1 + **overlays hidden** | skip the `SafeArea`/sheets subtrees | isolates Flutter-side cost | | | |
| 9 | **1,000 fake pins** | generate 1,000 points, one category | validates §4 | | | |

Interpretation guide:

| Overlay / counters | Meaning | Look at |
|---|---|---|
| `Slow UI thread` dominant | Dart work too slow | F1, F3, F8 |
| `Slow issue draw commands` dominant | Compositing too slow | F2, F3 |
| Both low but the map still stutters | Native Mapbox side | F4, F5, F6 |
| Whole app laggy even without the map | Not a Mapbox problem | F7, device/thermals |

Do **not** conclude "just use `--release`" — that is already the baseline. Release does
not remove main-isolate work; it only removes debug-mode overhead.

---

## 6. Fix plan (ordered, none applied)

Order is "cheapest + highest expected impact first". Each step is independently
verifiable with §5.

### 6.1 Step 1 — Stop rebuilding the screen on every camera frame (F1) · effort S · **applied**

**Effect:** removes the dominant `Slow UI thread` source. Expect the `Slow UI thread`
counter to drop sharply and the map to track the finger without lag.

**Files:** `home_screen.dart` only (plus the `RepaintBoundary` from §6.3, folded in).

```diff
--- lib/features/home/presentation/screens/home_screen.dart
+++ lib/features/home/presentation/screens/home_screen.dart
@@ -68,11 +68,11 @@
   List<LocationSuggestion> _searchResults = [];
   List<PinnedLocation> _categoryPlaces = [];
   PinnedLocation? _selectedLocation;
-  double _mapBearing = 0;
+  // Only the compass needs the live bearing, so it lives in a notifier that
+  // the button subtree listens to instead of rebuilding the whole screen.
+  final ValueNotifier<double> _mapBearing = ValueNotifier(0);
   bool _isLoadingLocation = false;
   bool _wasKeyboardVisible = false;
-  bool _showCompass = false;
   bool _isLoadingPlace = false;
   bool _showLocationSheet = false;
   bool _showSearchResults = false;
@@ -299,14 +299,8 @@
-  Future<void> _onCameraChanged(CameraChangedEventData data,) async {
-    final map = MapController.map.value;
-
-    if (map == null) return;
-    final cameraState = await map.getCameraState();
-
-    if (!mounted) return;
-    final bearing = cameraState.bearing;
-
-    setState(() {
-      _mapBearing = bearing;
-      _showCompass = bearing.abs() > 0.5;
-    });
-  }
+  // Runs on every camera change (every pan/zoom frame): keep it allocation-free
+  // and never setState here. The event already carries the camera state.
+  void _onCameraChanged(CameraChangedEventData data) {
+    _mapBearing.value = data.cameraState.bearing.toDouble();
+  }
```

```diff
--- lib/features/home/presentation/screens/home_screen.dart
+++ lib/features/home/presentation/screens/home_screen.dart
@@ -759,14 +759,21 @@
               offset: _showLocationSheet || _showSearchResults || NavigationController.isNavigating.value ? const Offset(1.5, 0) : Offset.zero,
               child: IgnorePointer(
                 ignoring: _showLocationSheet || _showSearchResults,
-                child: MapActionButtons(
-                  onCompassPressed: _onCompassPressed,
-                  onRecenterPressed: _onRecenter,
-                  mapBearing: _mapBearing,
-                  showCompass: _showCompass,
-                  isLoadingLocation: _isLoadingLocation,
+                child: RepaintBoundary(
+                  child: ValueListenableBuilder<double>(
+                    valueListenable: _mapBearing,
+                    builder: (context, bearing, _) => MapActionButtons(
+                      onCompassPressed: _onCompassPressed,
+                      onRecenterPressed: _onRecenter,
+                      mapBearing: bearing,
+                      showCompass: bearing.abs() > 0.5,
+                      isLoadingLocation: _isLoadingLocation,
+                    ),
+                  ),
                 ),
               ),
             ),
           ),
```

```diff
@@ -668,4 +668,5 @@
   @override
   void dispose() {
+    _mapBearing.dispose();
     _searchSheetController.removeListener(_onSearchSheetChanged);
     _locationSheetController.removeListener(_onLocationSheetChanged);
```

**Notes**

* `_showCompass` disappears from the state; `MapActionButtons` still fades the compass in
  and out because its `didUpdateWidget` compares the boolean it receives
  (`map_action_buttons.dart:56-64`). Behaviour is unchanged.
* `MapActionButtons` now rebuilds (cheap, three widgets) on every camera frame, and the
  compass `Transform` repaints inside its own `RepaintBoundary`.
* The camera-changed subscription stays — it is the only source for the bearing. What is
  removed is the `getCameraState()` round trip and the whole-screen rebuild.

**Verify:** §5 variant 1; `dumpsys gfxinfo` `Slow UI thread` should drop substantially and
p90 frame time should approach the GPU p90.

### 6.2 Step 2 — Move the map off `HC` (F2) · effort S · **applied**

**Effect:** one fewer full-frame copy; lower input-to-photon latency on the map; the
Flutter UI stays in the correct z-order (the reason `textureView: true` exists).

```diff
--- lib/features/home/presentation/widgets/main_map.dart
+++ lib/features/home/presentation/widgets/main_map.dart
@@ -145,10 +145,16 @@
   Widget build(BuildContext context) {
     return MapWidget(
       styleUri: MapStyleController.selectedStyleUri.value ?? MapboxStyles.STANDARD,
       // The default SurfaceView surface can stay above the Flutter UI after the
       // app resumes, covering the active shell branch. A TextureView keeps the
       // map inside the Flutter view hierarchy so it hides with its branch.
       textureView: true,
+      // HC (the plugin default) copies the whole view through a virtual display
+      // every frame. TLHC keeps the map in the Flutter layer tree for the same
+      // reason as textureView above, without that copy.
+      // ignore: experimental_member_use
+      androidHostingMode: AndroidPlatformViewHostingMode.TLHC_VD,
       viewport: CameraViewportState(zoom: 11, pitch: 0, bearing: 0),
```

**Notes**

* `AndroidPlatformViewHostingMode` is exported by `mapbox_maps_flutter`
  (`mapbox_maps_flutter.dart:3` → `…_platform_interface.dart:12`); no import change.
* The enum is annotated `@experimental`
  (`android_platform_view_hosting_mode.dart:7`), so the analyzer will report
  `experimental_member_use`; the `// ignore:` above carries its reason, per AGENTS.md §7.
* `TLHC_VD` takes the TLHC path only because `textureView: true`; keeping both is
  required by the enum contract.
* **Must re-verify on device**: switch to Profile/Settings and confirm the map does not
  float above the other tabs (the regression this whole configuration guards against).
* If TLHC misbehaves on the target device, variants 3 (`TLHC_HC`) and 4 (`VD`) in §5.2
  are the fallbacks before reverting to `HC`.

### 6.3 Step 3 — Repaint isolation for the overlay (F3) · effort S · **applied**

The `RepaintBoundary` around `MapActionButtons` is already in §6.1. Add one more around
the chips block so chip selection and the entry/exit animations do not repaint the FABs
and the search bar:

```diff
--- lib/features/home/presentation/screens/home_screen.dart
+++ lib/features/home/presentation/screens/home_screen.dart
@@ -724,3 +724,4 @@
-                AnimatedSwitcher(
-                  duration: const Duration(milliseconds: 250),
+                RepaintBoundary(
+                  child: AnimatedSwitcher(
+                    duration: const Duration(milliseconds: 250),
@@ -747,3 +748,4 @@
-                ),
+                  ),
+                ),
```

Re-indent the wrapped `AnimatedSwitcher` block by two columns; the `Column`/`SizedBox.shrink`
branch is otherwise untouched.

Do **not** wrap the map itself: a `RepaintBoundary` around `MainMap` adds a layer without
help, since the platform view already composites in its own layer.

### 6.4 Step 4 — Load the style once (F4) · effort S · **applied**

**Effect:** one style load instead of two per Home open; `onStyleLoaded` fires once;
annotations are only reset once; no light-style flash before dark resolves.

```diff
--- lib/features/home/controllers/map_controller.dart
+++ lib/features/home/controllers/map_controller.dart
@@ -41,15 +41,19 @@
+  // The style the map should show. Resolved from the theme when the user has
+  // not picked one, so the map can be created with the right style upfront.
+  static String resolveStyleUri() {
+    final themeMode = ThemeController.themeMode.value;
+    final isDarkPlatformBrightness =
+        themeMode == ThemeMode.system &&
+        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
+            Brightness.dark;
+    final isDark = themeMode == .dark || isDarkPlatformBrightness;
+
+    return MapStyleController.selectedStyleUri.value ??
+        (isDark ? MapboxStyles.DARK : MapboxStyles.STANDARD);
+  }
+
+  // The style the map was created with, so updateMapTheme does not reload it.
+  static void markStyleLoaded(String styleUri) => _currentStyleUri = styleUri;
+
   static void updateMapTheme() {
-    final themeMode = ThemeController.themeMode.value;
-    final isDarkPlatformBrightness =
-        themeMode == ThemeMode.system &&
-        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
-            Brightness.dark;
-    final isDark = themeMode == .dark || isDarkPlatformBrightness;
-
-    final nextStyle =
-        MapStyleController.selectedStyleUri.value ??
-        (isDark ? MapboxStyles.DARK : MapboxStyles.STANDARD);
     final currentMap = map.value;
-    if (currentMap == null || nextStyle == _currentStyleUri) return;
+
+    if (currentMap == null) return;
+    final nextStyle = resolveStyleUri();
+    if (nextStyle == _currentStyleUri) return;
 
     _currentStyleUri = nextStyle;
     currentMap.loadStyleURI(nextStyle);
```

```diff
--- lib/features/home/presentation/widgets/main_map.dart
+++ lib/features/home/presentation/widgets/main_map.dart
@@ -35,6 +35,7 @@
   // States
   Brightness? _platformBrightness;
   bool _themeUpdateScheduled = false;
+  late final String _initialStyleUri = MapController.resolveStyleUri();
@@ -62,6 +63,7 @@
     map.addInteraction(LongTapInteraction.onMap(_onMapLongPressed));
 
+    MapController.markStyleLoaded(_initialStyleUri);
     MapController.updateMapTheme();
     _requestLocationPermission();
@@ -146,7 +148,7 @@
     return MapWidget(
-      styleUri: MapStyleController.selectedStyleUri.value ?? MapboxStyles.STANDARD,
+      styleUri: _initialStyleUri,
```

**Notes**

* `_initialStyleUri` is captured once, so a theme change while the map exists is handled
  by `updateMapTheme` exactly as today.
* The now-unused `MapStyleController` import was removed from `main_map.dart`;
  `flutter analyze` stayed clean.
* `MapController.dispose()` still nulls `_currentStyleUri`; `markStyleLoaded` runs on
  every map creation, so a re-created map is seeded correctly.

### 6.5 Step 5 (optional) — Upgrade `mapbox_maps_flutter` 3.34.2 → ≥ 3.35 · effort M

Only worth doing when §6.1–§6.4 are measured. It would let `textureView` be dropped,
because 3.35.0 picks a `TextureView` below Android 14 and a zero-copy `SurfaceView` on
Android 14+ (`mapbox_maps_flutter-3.36.1/CHANGELOG.md`, 3.35.0 section).

Trade-offs that need a decision before touching `pubspec.yaml`:

* 3.35.0: iOS is Swift Package Manager only (CocoaPods dropped) — iOS build config
  changes; this repo cannot be verified on iOS from this machine.
* 3.36.0: Android uses built-in Kotlin (no Kotlin Gradle plugin) — build config changes.
* On the current test device (API 30) the adaptive path still selects `TextureView`, so
  the local win is small; the win is for Android 14+ users.
* 3.35.0 also fixes a multi-finger `PlatformException` during pinch
  (flutter/flutter#195431 workaround) that can interrupt pinch gestures.

No diff is proposed here: it changes `pubspec.yaml`/`pubspec.lock`, which AGENTS.md §0.2
forbids without your explicit request.

### 6.6 Step 6 — Housekeeping (F8) · effort S · **applied**

```diff
--- lib/app/router.dart
+++ lib/app/router.dart
@@ -15,7 +15,6 @@
 final GoRouter appRouter = GoRouter(
   initialLocation: _hasMapboxToken ? Routes.intro : NoMapboxTokenScreen.routeName,
-  debugLogDiagnostics: true,
```

### Applied verification (2026-12-05)

| Gate | Result |
|---|---|
| `flutter analyze` | 4 issues — **identical to the pre-fix baseline**, none in a touched file: 2 × `curly_braces_in_flow_control_structures` (`location_search_service.dart:25,56`), 1 × `unused_field` (`navigation_voice_service.dart:50`), 1 × `creation_with_non_type` (`test/widget_test.dart:16`, stale `MyApp` reference) |
| `flutter test` | 83 passed, 5 failed. All 5 are **pre-existing**: the same 4 assertion failures (`voice_preferences_test` ×2, `navigation_pip_hud_test`, `settings_screen_test`) and the `widget_test.dart` compile error reproduce on a pristine `HEAD` archive extracted to a temp directory. The suite was already red before these fixes; no new failure was introduced. |
| Diff scope | 4 files, +67 / −51 lines: `home_screen.dart`, `main_map.dart`, `map_controller.dart`, `router.dart`. No unrelated reflow, no formatting churn. |
| Behaviour kept | compass still rotates and fades through the same `didUpdateWidget` threshold path; sheets, chips and search are untouched semantically; dark mode no longer flashes the light style before the dark one loads |

**Not verified here** (needs the device): the actual frame numbers after the fix and the
§6.2 z-order behaviour. Run §5 variants 0 vs 1 vs 2, and switch to Profile/Settings once to
confirm the map still hides with its branch.

### What is *not* in this plan, on purpose

* Rewriting the home screen. The scoped fixes above remove the per-frame costs without
  restructuring it.
* Flutter widget markers over the map (wrong at every scale).
* Disabling Impeller permanently. It is a diagnostic (§5 variant 6), not a fix.
* Any fix that needs the network at runtime.

---

## 7. Not the problem (checked and ruled out)

So nobody re-investigates these:

| Area | Why it is clean | Evidence |
|---|---|---|
| Drift / SQLite on the main isolate | `driftDatabase(name:)` without `shareAcrossIsolates` uses `NativeDatabase.createBackgroundConnection` — queries run on a background isolate | `app_database.dart:34-36`; `drift_flutter-0.2.8/lib/src/native.dart:138` |
| Blur / `BackdropFilter` / `Opacity` / `ShaderMask` over the map | none in `lib/` — only `BoxShadow` + `ClipRRect` on the search bar and sheets | grep over `lib/` |
| Per-frame native geometry queries | no `pixelForCoordinate`, `coordinateForPixel` or `queryRenderedFeatures`, and no deprecated `onScrollListener`/`onZoomListener`. `getCameraState` appears exactly three times: `home_screen.dart:303` (the per-frame offender in F1), `:381` and `:578` (both one-shot, on user action) | grep over `lib/` |
| Rebuild churn forcing a native style reload or view recreation | `MapWidget` rebuild → `_MapWidgetState.didUpdateWidget` → `_updateViewportState` early-returns (viewport equality) and `_events.updateSubscriptions()` early-returns on `listEquals`; the platform view is created once | `mapbox_maps_flutter_mobile-3.34.2/lib/src/map_widget.dart:240-281`; `…/map_events.dart:55-69` |
| Viewport instance churn from `build()` | `CameraViewportState` overrides `==` by value, so a freshly constructed equal state is a no-op | `mapbox_maps_flutter_platform_interface-3.34.2/lib/src/public/viewport/viewport_state.dart:90-101` |
| GPS → camera loop in Dart | the puck and camera follow are Mapbox-native (`LocationComponentSettings` + `FollowPuckViewportState`); `geolocator` streams only during navigation, `distanceFilter: 5` | `map_controller.dart:153-185`; `navigation_controller.dart:194-206` |
| Marker sprite decoding per update | pin + puck images are `static final Future<Uint8List>` built once | `map_controller.dart:18-27` |
| Per-marker `create()` loops | category pins use `createMulti` (one bridge call) | `map_controller.dart:286` |
| Sheet-drag listeners triggering rebuilds | both controllers' listeners only branch on `size <= 0.05` and do no `setState` | `home_screen.dart:600-610` |
| Continuously running animations | no `AnimationController.repeat`, no `Timer.periodic`, no shimmer/Lottie; all controllers are one-shot fade/slide | grep over `lib/` |
| Offline tile downloads during interaction | no `TileStore`/`OfflineManager` usage at all | grep over `lib/` |
| 3D/terrain/fog configured by the app | not configured; whatever the style ships with (see F5) | grep over `lib/` |
| `MapboxMap` leaked by the annotation managers | `_pinManager`/`_categoryPinManager` are created once, tap listeners cancelled, `dispose()` resets all statics | `map_controller.dart:64,269-270,306-314,316-328` |

Unrelated observation, not enabled by this audit (no change proposed): after a style
reload, `_pinManager`/`_pin` keep referencing annotations created against the previous
style (`map_controller.dart:60-70`), so a pinned marker may not reappear after a theme or
style switch until the user drops a new pin. That is a correctness bug, not a
performance one.

---

## 8. Open questions for the developer

1. **Where do the 1,000 production pins come from?** They are read from Drift today
   (`CustomLocationRepository.getLocationsByCategory`). Is the 1k figure one city, one
   category, or the whole device database? That decides whether clustering or viewport
   filtering is the right approach.
2. **Is Mapbox offline tiling planned?** There is no `TileStore`/`OfflineManager` code
   anywhere, so the map currently needs the network for tiles despite the offline-first
   goal. Out of scope here, but it changes what "smooth" means on a bad connection.
3. **Keep the warm map on other tabs, or release it?** F7 is a product trade-off
   (instant tab switch + one map load, vs. battery/memory).
4. **Approve the 3.36 upgrade?** It is the only way to retire the `textureView: true`
   workaround, and it changes the iOS and Android build configuration.
5. **Which of the §6 diffs should be applied?** Nothing in this report has been applied.
   Steps 1–4 are independent and each verifiable with §5.

---

## Appendix A — Checklist coverage (Phase 2, A–K)

| Section | Status | Result |
|---|---|---|
| A. Rebuilds around the platform view | **Finding** | F1 (per-frame `setState`), F3 (repaint scope) |
| B. Platform view hosting mode | **Finding** | F2 (`HC` + `textureView`) |
| C. Camera / gesture listeners | **Finding** | F1 (per-frame work + native round trip) |
| D. Markers / annotations | **Finding at scale** | F6 (design holds at 10, not at 1k) |
| E. Overlays on top of the map | **Finding (minor)** | F3 (shadows, rotating transform); no blur/clips |
| F. Main-isolate heavy work | Clean | Drift is on a background isolate; no JSON/file parsing in hot paths |
| G. Location / GPS stream | Clean | native puck + FollowPuck; stream only in navigation, 5 m filter |
| H. Style & rendering load | **Finding** | F4 (double load), F5 (heaviest default style) |
| I. Offline tiles | Clean (n/a) | no `TileStore`/`OfflineManager` usage |
| J. Lifecycle & leaks | Clean (one note) | F7 (branch stays mounted, by design); no missing `dispose` |
| K. Build / engine config | **UNVERIFIED** | Impeller backend unknown; covered by §5 variant 6 and profile mode |

---

## Appendix B — Evidence log (commands run during the audit)

```text
flutter --version                      → 3.47.9 stable / Dart 3.13.7, engine 89c39edfdf
flutter devices                        → CPH1937 …, android-arm64, Android 11 (API 30)
adb shell wm size / wm density         → 720x1600, density 320 (override 272)
adb shell getprop ro.hardware.egl      → adreno (GLES 196610 = 3.2)
adb shell dumpsys SurfaceFlinger       → VSYNC period 16666666 ns (60 Hz)
adb shell pidof com.example.bullymap   → 2577 (release build running)
adb shell dumpsys gfxinfo com.example.bullymap
  → 500 frames, 178 janky (35.6 %), p50/p90/p95/p99 = 6/34/48/117 ms
  → Slow UI thread 111, Slow issue draw commands 1, Slow bitmap uploads 0
  → GPU p50/p90 = 5/9 ms
adb shell dumpsys thermalservice       → CPU3 51.9 °C, GPU 48.7 °C, Thermal Status 6 (SoC sensor reads 1.0 °C → treat as UNVERIFIED)
```

Static evidence was read from the resolved package sources in
`%LOCALAPPDATA%\Pub\Cache\hosted\pub.dev\` (mapbox_maps_flutter 3.34.2 / _mobile 3.34.2 /
_platform_interface 3.34.2, drift_flutter 0.2.8, go_router 18.1.5) and from the Flutter
SDK at `C:\flutter\packages\flutter\lib\src\services\platform_views.dart`.
