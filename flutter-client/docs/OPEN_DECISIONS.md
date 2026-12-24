[← Docs index](README.md)

# Open Decisions [TBD]

1. State management: the app uses static controllers + `ValueNotifier` (no Riverpod/BLoC), and `go_router` is in use. Decide whether to keep that pattern or adopt a package; until then, match the existing pattern ([§2](TECH_STACK.md), [§0.7](HUMAN_CODE_PROTECTION.md) Rule 2).
2. Navigation depth: the current implementation is Directions API + custom UI. Decide whether to move to the Mapbox Navigation SDK (higher cost, more native work).
3. Backend integration: the server is an ASP.NET Core Web API in `../../backend/` (see [§2](TECH_STACK.md) and `../../backend/AGENTS.md`). Decide when and how the Flutter client adopts its auth and place/submission endpoints; until then the client stays local-only.
4. Ads: does the legacy ads video feature carry over?
5. Offline maps required?
6. Localization languages.
7. Minimum OS versions: current targets are Android 7.0 (API 24) and iOS 15.0 ([§3](ENVIRONMENT_SETUP.md)); confirm they stay for release.
8. Analytics/crash reporting (e.g. Crashlytics), and its privacy impact.
