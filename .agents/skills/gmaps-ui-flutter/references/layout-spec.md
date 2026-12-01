# Layout spec (Google Maps–style, phone portrait)

Values are approximations of the public Google Maps mobile UI, not official numbers. Use the tokens in `assets/widgets/map_tokens.dart` so they can be tuned in one place.

## Z-order (bottom to top)

```
1. MapWidget (Mapbox)                       full screen, edge to edge
2. Map controls (layers, my-location)       right side, float above sheet
3. Bottom sheet / ETA bar                   anchored to bottom
4. Top overlays (search bar, chips, banner) below status bar
5. Transient (snackbar, loading, dialogs)
```

The map extends behind the status bar and home indicator. Overlays handle their own safe area.

## Modes

| Mode | Top | Bottom | Right-side controls |
|---|---|---|---|
| `explore` | Search bar + category chips | Optional "Explore nearby" peek sheet | Layers (below chips), My-location (bottom-right) |
| `placeDetail` | Search bar (shows place name) + chips | Draggable sheet: peek / half / full | Visible at peek and half; hide at full |
| `directionsPreview` | Origin/destination card + travel-mode tabs | Route summary card with Start | My-location only |
| `navigating` | Green maneuver banner | ETA bar (minutes, distance, arrival, exit) | Re-center ("Re-center" pill) and mute; layers hidden |

## Top search bar

- Height 48, corner radius 24, horizontal margin 12, top margin 8 below safe area.
- Elevation 3 (soft shadow). Surface white (light) or `#303134` (dark).
- Left: menu or back icon (24px, grey `#5F6368`). Center: hint text 16sp. Right: avatar (32 circle) or mic.
- Tapping opens a full-screen search route; do not make it an inline TextField on the map.

## Category chips

- Row sits 8 below the search bar. Height 32, radius 16, horizontal gap 8, horizontal scroll, left padding 12.
- Chip: surface color, elevation 2, leading icon 18px, label 14sp medium.
- Selected chip: filled with tinted blue (`#E8F0FE` light), blue text and icon.

## Map controls

- Round buttons 40x40, surface color, elevation 2, icon 24 grey. Spacing between buttons 12. Right margin 12.
- Layers button: top-right, aligned under the chips (about 8 below).
- My-location button: bottom-right, 16 above the sheet's current top edge. It follows the sheet while dragging.
- My-location states: `idle` (grey crosshair), `located` (blue crosshair), `following` (blue filled navigation arrow). Tap cycles idle → located → following.
- Hide controls with a short fade when the sheet exceeds ~60% of screen height.

## Bottom sheet (place details)

- Top corners radius 16 (28 if you want pure Material 3). Grabber 32x4, radius 2, centered, 8 from top, color `#DADCE0`.
- Snap points as fractions of height: peek 0.22, half 0.55, full 0.95. Default to peek on select.
- Peek content: place name (20sp, medium), category and rating line (14sp grey), action row.
- Action row: primary filled pill "Directions" (blue), then outlined pills "Start", "Save", "Share". Pill height 36, radius 18.
- Full content: photos strip, address / hours / phone / website rows with leading icons, reviews.
- Sheet must not block map pan outside its area. Use `DraggableScrollableSheet` inside `Positioned.fill` so empty areas pass touches through.

## Directions preview

- Top card: two rows (origin dot, destination pin), swap button on the right, white surface, radius 16, margin 12.
- Travel-mode tabs under it: drive, transit, walk, bike icons with times; selected tab has blue underline.
- Route line: primary `#4285F4`, width 6, rounded caps and joins. Alternates: `#9AA0A6`, width 5, drawn below primary.
- Bottom card: ETA in green (`#188038`) 24sp, distance grey, "Start" filled blue pill.
- Fit camera to route bounds with padding: top 180, bottom 260, left/right 48.

## Turn-by-turn navigation

- Top banner: dark green `#0B8043`, radius 16, white text. Maneuver icon 48, distance 28sp bold, street name 18sp. Optional second row for the next maneuver.
- Bottom ETA bar: white, top radius 16, 72 high. Center: minutes in green 22sp, then "distance · arrival time" grey 14sp. Right: close/exit button.
- Camera: tilted 45–60 degrees, zoom 17–18, bearing follows heading, user puck lower third of the screen (use camera padding top larger than bottom).
- If the user pans the map, show a "Re-center" pill bottom-left; tapping resumes following.

## Dark mode

- Surfaces `#303134`, icons `#E8EAED`, elevated surface `#3C4043`.
- Use a dark Mapbox style. Route blue shifts to `#8AB4F8`.

## Motion

- Sheet snaps: 250ms, `Curves.easeOutCubic`.
- Camera flyTo on place select: 600–900ms.
- Overlay changes between modes: 200ms fade + 8px vertical slide. Avoid hard cuts.
