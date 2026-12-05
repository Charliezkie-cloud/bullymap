---
name: bullymap-flutter-map-perf-investigation
description: Investigate lag, jank and choppy panning/zooming of the Mapbox map on Bully Map's home screen (Flutter + mapbox_maps_flutter, Android). Read-only audit that produces a ranked root-cause report with evidence and a fix plan. Use when the map or home screen feels laggy, even in --release.
---

# Bully Map — Home Screen Mapbox Performance Investigation

## Purpose
Find **why** the home screen map is laggy/choppy on physical Android devices (even `--release`), prove it with evidence, and produce a prioritized fix plan.

This is an **investigation**, not a refactor.

## Hard rules
1. **Read-only by default.** Do NOT edit `home_screen.dart`, `main_map.dart`, `map_controller.dart`, `pinned_location.dart` or any existing file. Propose patches as diffs in the report; apply only if the user explicitly says so.
2. **Evidence or it didn't happen.** Every finding cites `file:line` and the exact code. If something can't be proven statically, label it `UNVERIFIED — needs runtime check` and give the exact experiment that would confirm it.
3. **Classify every finding by the thread it hurts:**
   - `UI` — Dart/main isolate (rebuilds, setState, heavy work)
   - `RASTER` — Flutter compositing (platform view mode, Impeller, overlays)
   - `NATIVE` — inside Mapbox (style, layers, annotations, tiles)
   - `BRIDGE` — Dart ⇄ native channel traffic (per-frame calls, per-marker calls)
4. **Design for scale.** Current markers ≈ 10, production target ≈ **1,000**. A pattern that's fine at 10 but breaks at 1k is a finding.
5. Offline-first app: never recommend fixes that require network at runtime.

## Inputs to read first
- `lib/**/home_screen.dart`, `main_map.dart`, `map_controller.dart`, `pinned_location.dart`
- Anything that builds `MapWidget` or holds `MapboxMap` (search, don't assume)
- `pubspec.yaml` (+ `pubspec.lock` for resolved `mapbox_maps_flutter` version)
- `android/app/build.gradle(.kts)`, `android/app/src/main/AndroidManifest.xml`
- State management providers/notifiers feeding the home screen
- Any offline / TileStore / Drift code called from the home screen

Locate the map entry points:
```
grep -rn "MapWidget(" lib/
grep -rn "MapboxMap" lib/
grep -rn "onMapCreated\|onStyleLoadedListener" lib/
```

---

## Phase 1 — Context inventory
Record in the report header:

| Item | Where to find |
|---|---|
| Flutter / Dart version | `flutter --version` (ask user if not runnable) |
| `mapbox_maps_flutter` resolved version | `pubspec.lock` |
| minSdk / targetSdk | `android/app/build.gradle` |
| Impeller explicitly toggled? | `AndroidManifest.xml` → `io.flutter.embedding.android.EnableImpeller` |
| `androidHostingMode` set? | `MapWidget(...)` args |
| State management | provider / riverpod / bloc / setState |
| Test device(s) model + Android version | ask user |
| Marker count now / target | 10 / ~1,000 |

---

## Phase 2 — Static analysis checklist
Go through every section. For each hit, record a finding (format in Phase 4).

### A. Rebuilds around the platform view — `UI` / `RASTER`
The map widget's ancestors must almost never rebuild.
```
grep -rn "setState" lib/  (then check which ones are ancestors of MapWidget)
grep -rn "ref.watch\|context.watch\|BlocBuilder\|Consumer\|Obx" <home screen files>
grep -rn "UniqueKey()\|ValueKey(DateTime" lib/
```
Flag:
- `setState` in the same `State` that builds `MapWidget`, especially from listeners/timers/streams
- `ref.watch` / `context.watch` in the `build()` that contains `MapWidget` (whole subtree rebuilds on any change)
- `MapWidget` built with a changing `key`, or recreated conditionally (`if (x) MapWidget(...)`) → native view torn down/recreated
- `MapWidget` args computed in `build()` that change each build (new `CameraOptions`, new style URI string, new lists)
- Missing `const` on static siblings
✅ Target: `MapWidget` in its own widget that builds once; UI overlays listen via `ValueListenableBuilder` / `select()` scoped to small widgets.

### B. Platform view hosting mode — `RASTER`
```
grep -rn "androidHostingMode\|AndroidPlatformViewHostingMode" lib/
```
Flag: not set explicitly (default may not be optimal for the device), or set to `HC`.
Record as `UNVERIFIED` and add to the Phase 3 A/B matrix: `TLHC_HC`, `TLHC_VD`, `HC`, `VD`.

### C. Camera / gesture listeners — `UI` / `BRIDGE`
```
grep -rn "onCameraChangeListener\|onScrollListener\|onZoomListener\|onMapIdleListener" lib/
grep -rn "getCameraState\|pixelForCoordinate\|coordinateForPixel\|queryRenderedFeatures" lib/
```
Flag:
- `setState` / provider writes inside per-frame listeners (camera change fires ~every frame while moving)
- Native round-trips per frame (`getCameraState`, `pixelForCoordinate`, `queryRenderedFeatures`) inside those listeners
- Heavy work (filtering markers, distance calc, DB query) on camera change instead of `onMapIdleListener` + debounce
✅ Target: per-frame listeners do nothing or update a `ValueNotifier`; real work runs on idle, debounced (~150–300 ms).

### D. Markers / annotations — `BRIDGE` / `NATIVE` (critical for 1k target)
```
grep -rn "createPointAnnotationManager\|PointAnnotationOptions\|createMulti\|\.create(" lib/
grep -rn "deleteAll\|\.delete(" lib/
grep -rn "rootBundle.load\|Image.asset\|toByteData" lib/
```
Flag:
- `manager.create(...)` in a loop (one bridge call per marker) instead of `createMulti`
- `deleteAll()` + recreate all markers on every update
- Annotation manager created more than once (e.g. in `onMapCreated` or `onStyleLoaded` that can fire repeatedly) → leaked managers/layers
- Marker image bytes loaded/decoded per marker or per update instead of once and cached
- Markers implemented as Flutter widgets in a `Stack` positioned over the map (per-frame sync) — **severe**
✅ Target at 1k: single `GeoJsonSource` (with `cluster: true`) + `SymbolLayer`/`CircleLayer`, images added to style once via `addStyleImage`, updates by replacing source data in one call.

### E. Overlays on top of the map — `RASTER`
```
grep -rn "BackdropFilter\|ImageFilter.blur\|Opacity(\|ShaderMask\|ClipRRect\|ClipPath" <home screen files>
grep -rn "AnimationController\|AnimatedBuilder\|Lottie\|Shimmer" <home screen files>
```
Flag:
- Blur/`BackdropFilter`, `Opacity`, clips, shader masks layered over the platform view (forces expensive compositing every frame)
- Continuously running animations (shimmer, Lottie, pulsing) over the map
✅ Target: solid/semi-transparent colors instead of blur; `FadeTransition` instead of `Opacity`; stop animations when idle.

### F. Main-isolate heavy work — `UI`
```
grep -rn "jsonDecode\|json.decode\|readAsString\|readAsBytes\|File(" lib/
grep -rn "compute(\|Isolate.run\|Isolate.spawn" lib/
grep -rn "NativeDatabase(\|NativeDatabase.createInBackground\|LazyDatabase" lib/
```
Flag:
- Large GeoJSON / JSON / file parsing on the main isolate during map load or updates
- Drift opened with `NativeDatabase(...)` instead of `NativeDatabase.createInBackground(...)`
- Synchronous loops over all locations in `build()` or listeners
- `print` / `debugPrint` / logging inside hot paths (still costs in release)

### G. Location / GPS stream — `UI` / `BRIDGE`
```
grep -rn "Geolocator\|getPositionStream\|location\.onLocationChanged\|LocationComponentSettings\|updateSettings" lib/
grep -rn "flyTo\|easeTo\|setCamera" lib/
```
Flag:
- High-frequency position stream with `setState` on the map's parent
- Calling `flyTo`/`easeTo` on every GPS tick (animations fight each other → stutter)
- Custom Flutter puck instead of Mapbox's native location puck

### H. Style & rendering load — `NATIVE`
```
grep -rn "loadStyleURI\|loadStyleJson\|styleUri\|MapboxStyles\." lib/
grep -rn "FillExtrusionLayer\|setStyleTerrain\|RasterDemSource\|setStyleAtmosphere\|Fog" lib/
grep -rn "addLayer\|addSource" lib/
```
Flag:
- Style (re)loaded in `build()` or more than once per screen lifetime
- 3D buildings, terrain, atmosphere/fog, many label layers on low/mid-range devices
- Sources/layers added in `onStyleLoaded` without guarding against duplicates

### I. Offline tiles — `NATIVE` / `UI`
```
grep -rn "TileStore\|OfflineManager\|loadTileRegion\|StylePackLoadOptions" lib/
```
Flag:
- Tile region downloads/checks running while the user interacts with the map
- Progress callbacks calling `setState` at high frequency
- Offline region existence checks on every screen open without caching the result

### J. Lifecycle & leaks — all
Flag:
- Listeners, streams, timers, `AnimationController`s not cancelled/disposed
- `MapboxMap` / annotation managers stored in providers that outlive the screen and get re-initialized
- Home screen kept alive in an `IndexedStack`/tab with map still rendering while hidden

### K. Build / engine config — `RASTER`
Flag (as `UNVERIFIED`, test in Phase 3):
- Impeller default on a GPU with known platform-view issues
- Running perf judgments from `flutter run --release` only, without profile-mode data

---

## Phase 3 — Runtime measurement protocol (user runs, agent prescribes)
The agent cannot measure frames itself. Give the user these exact steps and a table to fill in.

1. Run in profile mode on the **physical device**:
   `flutter run --profile`
2. Temporarily enable `showPerformanceOverlay: true` on `MaterialApp`.
3. Same scripted gesture each test: ~10 s of panning + 3 pinch zooms + 1 marker tap.
4. Optional: DevTools → Performance → record the gesture, export the timeline.

Interpretation:
| Overlay result | Meaning | Look at |
|---|---|---|
| UI (bottom) bar red | Dart work too slow | A, C, F, G |
| Raster (top) bar red | Compositing too slow | B, E, K |
| Both green but map stutters | Native Mapbox side | D, H, I |
| Whole app laggy, even without map | Not a Mapbox problem | F, J, device |

A/B matrix — change **one variable at a time**:
| # | Variant | How | Smooth? (Y/N) | Notes |
|---|---|---|---|---|
| 0 | Baseline | current code | | |
| 1 | Hosting `TLHC_HC` | `androidHostingMode:` | | |
| 2 | Hosting `TLHC_VD` | | | |
| 3 | Hosting `HC` | | | |
| 4 | Hosting `VD` | | | |
| 5 | Impeller off | `flutter run --profile --no-enable-impeller` | | |
| 6 | Minimal style | `MapboxStyles.LIGHT`, no 3D/terrain | | |
| 7 | No markers | skip annotation setup | | |
| 8 | No overlays | hide UI stacked over map | | |
| 9 | 1k fake markers | generate 1,000 points | | scale test |

---

## Phase 4 — Report format
Produce `docs/perf/home-map-investigation.md` (new file only), structured as:

```
# Home Screen Map Performance Investigation — <date>

## 1. Summary
- Top 3 suspected root causes (one line each, with confidence: High/Med/Low)
- Overall verdict: UI-bound / Raster-bound / Native-bound / Mixed / Unknown (needs Phase 3)

## 2. Environment
<Phase 1 table>

## 3. Findings
| ID | Severity | Thread | File:Line | Evidence (code) | Why it janks | Fix | Effort |
|----|----------|--------|-----------|-----------------|--------------|-----|--------|
| F1 | Critical | UI | home_screen.dart:142 | `setState` in onCameraChangeListener | rebuilds map subtree every frame | ValueNotifier + idle debounce | S |

## 4. Scale risks (10 → 1,000 markers)
Patterns that pass now but will fail at production scale.

## 5. Runtime experiments
<Phase 3 matrix, pre-filled with the variants most relevant to the findings>

## 6. Fix plan (ordered)
1. Cheapest + highest impact first
2. Each step: what to change, in which NEW or existing file, expected effect, how to verify
3. Proposed diffs (not applied)

## 7. Not the problem
Things checked and ruled out, so nobody re-investigates them.

## 8. Open questions for the developer
```

Severity:
- **Critical** — causes jank every frame during map interaction now
- **High** — causes jank in common flows, or will at 1k markers
- **Medium** — measurable cost, situational
- **Low** — hygiene / future-proofing

Effort: **S** (< 1 h), **M** (half day), **L** (> 1 day / architectural)

---

## Anti-patterns to avoid in recommendations
- Don't recommend "just use `--release`" — already done.
- Don't recommend disabling Impeller permanently as the fix; treat it as a diagnostic, then pin Flutter version or file an issue.
- Don't recommend Flutter widget markers over the map at any scale.
- Don't recommend network-dependent fixes (app is fully offline).
- Don't propose rewriting the screen when a scoped fix (isolate the `MapWidget`, swap annotations for a GeoJSON layer) solves it.

## Done when
- Every checklist section A–K was checked and noted (finding or "clean").
- Every finding has file:line evidence and a thread classification.
- The report includes the Phase 3 matrix tailored to the findings.
- No existing source file was modified.