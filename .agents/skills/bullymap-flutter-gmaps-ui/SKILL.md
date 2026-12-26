---
name: bullymap-flutter-gmaps-ui
description: Build or modify the UI of a Flutter (Android + iOS) geo-mapping app so it follows the Google Maps layout and interaction patterns, using mapbox_maps_flutter, Riverpod, and Material 3. Use this skill whenever the user works on map screens, search bar, category chips, place bottom sheets, my-location/layers buttons, route preview, turn-by-turn navigation banners or ETA bars, or says "make it look like Google Maps", "Google Maps style", "map UI", "map overlay", or "bottom sheet over the map" — even if they don't name this skill.
---

# Google Maps–style UI for Flutter + Mapbox

The goal is a map app whose layout and behavior feel familiar to anyone who has used Google Maps, while staying legally and technically clean: Mapbox renders the map, Flutter renders every control on top of it.

## Core idea: one map, mode-driven overlays

The map widget never gets rebuilt or replaced. A single `Stack` holds the `MapWidget` at the bottom, and Flutter overlays change based on a `MapMode`:

```
explore ──tap place──▶ placeDetail ──Directions──▶ directionsPreview ──Start──▶ navigating
   ▲                        │                            │                         │
   └────────── back / close ┴────────────────────────────┴──────── Exit ───────────┘
```

Why: recreating the map on each screen causes flicker, loses camera state, and is the usual cause of jank on mid-range Android devices. Keep one map instance and swap overlays.

## Workflow

1. Read `references/layout-spec.md` for exact dimensions, colors, z-order, and behavior per mode.
2. Read `references/mapbox-integration.md` before touching map settings, camera, route lines, or the location puck. Mapbox plugin APIs change between versions, so check the version in `pubspec.yaml` and confirm method names against it.
3. Copy the needed widgets from `assets/widgets/` into the project's `lib/` (follow the project's existing folder structure rather than dumping them in one folder). Adapt names and tokens; do not leave them as untouched copies if the project has its own theme.
4. Wire state through Riverpod (see `assets/widgets/map_state.dart`). Widgets stay dumb; providers own mode, selected place, travel mode, and selected category.
5. Test on a physical Android device in release mode and on an iOS device. Emulators hide the performance problems that matter here.

## Rules that prevent common problems

- **Overlays must not rebuild the map.** Keep `MapWidget` in a `const`-like position in the Stack; put overlay state in separate `Consumer` widgets so a sheet drag doesn't rebuild the map subtree.
- **Throttle sheet-driven updates.** Moving the my-location button with the sheet is fine (cheap Flutter layout). Moving the *map camera* on every drag frame is not; update camera padding only when the sheet settles.
- **Use camera padding, not offset math.** When the bottom sheet covers part of the screen, pass bottom padding in `CameraOptions` so a selected place centers in the visible area.
- **Hide Mapbox built-ins you replace** (compass, scale bar) but keep the Mapbox logo and attribution visible, only repositioned with margins. Removing them violates Mapbox's terms.
- **Don't copy Google branding.** No Google logo, no Google icons or Product Sans. Use Material Icons and Roboto. Layout patterns and general look are fine; assets and marks are not. Tokens in this skill are approximations observed from the public UI, not official values.
- **Accessibility:** every icon button needs a `tooltip` or `Semantics` label, tap targets at least 40x40 (Google's map buttons are 40; use 48 where space allows), and contrast checked in both light and dark.
- **Dark mode:** pair a dark Mapbox style with the dark theme; switch both from one source of truth (`Theme.of(context).brightness`).
- **Safe areas:** top overlays respect `MediaQuery.padding.top`; bottom controls respect the home indicator on iOS.

## Things to flag to the user when you see them

- `setState` on a screen-level widget during sheet drags (rebuilds everything).
- Hundreds of `PointAnnotation`s created one by one instead of a source/layer with clustering. This hurts performance once markers exceed a few hundred.
- Location permission requested at app start instead of when the user taps my-location.
- Turn-by-turn without a background location strategy (Android foreground service, iOS background mode), since it will stop when the screen locks.

## Output expectations

When asked to build a screen: deliver the widget files, the providers, and a short note listing which Mapbox/plugin calls need verification against the installed version. When asked to restyle an existing screen: show a diff-style summary of what changed and why it moves the UI closer to the spec.
