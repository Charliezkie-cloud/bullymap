---
name: bullymap-flutter-skeleton
description: Replace existing content loaders in Flutter screens/widgets with skeleton UI that mirrors the populated layout. Use when asked to add, convert, fix or review skeleton, shimmer or loading placeholders.
---

# Flutter Skeleton UI

## Goal
Replace content loaders with a skeleton that has the same structure as the populated UI: label -> label bone, avatar -> circle bone, card -> card, list -> list. No layout jump when data arrives.

## Scope
- Target: the screen, widget or folder the user names. If none is named, scan `lib/`, report the inventory, and ask which to convert.
- Change presentation only. Do not touch repositories, DAOs, providers' business logic or navigation.
- Do not refactor unrelated code, even in large files.

## Step 1: Find loaders
Search the target for:
- `CircularProgressIndicator`, `LinearProgressIndicator`, `CupertinoActivityIndicator` (including `.adaptive`)
- `SpinKit`, `Lottie`, `Shimmer`, "Loading" text
- Custom widgets named `*Loader`, `*Loading`, `*Spinner`
- Loading branches: `.when(loading:`, `AsyncLoading`, `FutureBuilder`, `StreamBuilder`, `isLoading`, bloc loading states

Follow shared loader widgets to every call site. Never edit a shared loader in place without checking all of them.

## Step 2: Classify each loader

| Loader is for | Action |
|---|---|
| First load of content (list, detail, profile, card) | Replace with skeleton |
| Button submit, save, delete, login | Keep |
| Determinate progress (download, import, offline region) | Keep |
| Pull-to-refresh, pagination footer | Keep (existing content stays visible) |
| Short action with no known result layout (GPS fix, route calculation) | Keep |
| Map view or other platform view | Never skeletonize or unmount it. Only skeletonize Flutter panels on top of it |
| Unclear | Ask |

Report before editing: `file:line | loader | replace/keep | reason`.
If a screen loads async data but has no loader, list it. Do not add one unless asked.

## Step 3: Setup
1. Check `pubspec.yaml`. If a skeleton or shimmer package already exists, report it and ask before adding another.
2. Otherwise run `flutter pub add skeletonizer` and read the resolved version. The notes below target 3.x. If an older version resolves, check its API and tell the user.
3. Configure once at the app root, following the app theme:

```dart
MaterialApp(
  builder: (context, child) => SkeletonizerConfig(
    data: SkeletonizerConfigData(brightness: Theme.of(context).brightness),
    child: child!,
  ),
)
```
Merge with any existing `builder`. Do not use `ThemeData.extensions` (removed in 3.0).

## Step 4: Build the skeleton
Read the populated widget completely first, including its child widgets.

**Rule: reuse the populated widget with fake data.** Do not hand-draw a second layout; it will drift.

```dart
final _fakePlaces = List.generate(
  6,
  (i) => Place(id: -i - 1, name: BoneMock.words(2), address: BoneMock.words(4)),
);

return placesAsync.when(
  data: (places) => places.isEmpty ? const EmptyPlaces() : PlaceList(places: places),
  error: (e, _) => PlacesError(error: e),
  loading: () => DelayedSkeleton(
    child: Skeletonizer(child: PlaceList(places: _fakePlaces)),
  ),
);
```

Mapping:

| Populated element | Skeleton treatment |
|---|---|
| `Text` (labels and values) | Automatic text bone; fake text of realistic length and line count |
| Avatar, thumbnail, network or file image | `Skeleton.replace` with the same width, height and shape, or pass a null image |
| Icon | Automatic bone |
| Chip, badge, button | Automatic; use `Skeleton.leaf` or `Skeleton.unite` if it breaks into fragments |
| `CustomPainter`, chart | `Skeleton.shade`, or replace with a same-size box |
| Slivers | `Skeletonizer.sliver` |
| App bar, back button, bottom nav | Keep outside the `Skeletonizer` so they stay real and usable |

Fallback: use `Skeletonizer.zone` with `Bone.*` only when the real widget cannot render with fake data (for example it reads a provider internally). State why in the report.

Constraints:
- Fake data never reaches state, cache or database.
- No tap, analytics, query or file read may fire from a skeleton. Check `initState` in child widgets.
- Item count fills about one viewport (4 to 8). Never use the real expected count.
- If a widget cannot take data through its constructor, propose a small presentational split. Do not fake the provider globally.

## Step 5: Prevent flicker
Local and offline reads often finish in milliseconds. Add this once to the shared widgets folder and reuse it. It reserves the layout and shows the skeleton only if loading lasts.

```dart
class DelayedSkeleton extends StatefulWidget {
  const DelayedSkeleton({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 200),
  });

  final Widget child;
  final Duration delay;

  @override
  State<DelayedSkeleton> createState() => _DelayedSkeletonState();
}

class _DelayedSkeletonState extends State<DelayedSkeleton> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () => setState(() => _visible = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Visibility(
        visible: _visible,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: widget.child,
      );
}
```

## State rules
- Order: error, first load, empty, data.
- Empty result is not loading. Show the empty state.
- A refresh or filter change with existing data keeps that data on screen. With Riverpod, check `skipLoadingOnReload` and `skipLoadingOnRefresh`.
- A failed load must leave the skeleton and show the error.

## Step 6: Verify
1. `flutter analyze` is clean for changed files.
2. Existing tests pass. Shimmer animates forever, so use `pump(duration)`, not `pumpAndSettle()`, while a skeleton is shown.
3. Add one widget test per converted screen: loading shows a `Skeletonizer`; data does not.
4. Ask the user to check on a device, with a temporary artificial delay: light and dark mode, small screen, large font scale, no overflow, no layout jump. Remove the delay afterwards.

## Final report
- Replaced (file and widget)
- Kept, with reason
- Fallback skeletons, with reason
- Issues noticed but not changed
- What was not verified