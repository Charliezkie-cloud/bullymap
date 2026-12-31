[← Docs index](README.md)

# Tech Stack

Versions are the constraints declared in `pubspec.yaml`; `pubspec.lock` has the resolved versions.

| Concern | Package / choice | Used for |
|---|---|---|
| Framework | Flutter (stable) | iOS + Android from one codebase. Dart SDK `^3.13.7`; lock requires Flutter `>=3.47.0` |
| Lints | `flutter_lints` `^6.0.0` (dev) | `analysis_options.yaml` |
| Material UI | `material_ui` `^1.13.0` | MaterialApp, Material widgets, themes. Import from `package:material_ui/material_ui.dart`, not `package:flutter/material.dart` |
| Maps | `mapbox_maps_flutter` `^3.34.2` | Map render, camera, annotations, map styles |
| Location | `geolocator` `^14.1.2` | Last-known/current position and the navigation position stream |
| Permissions | `permission_handler` `^13.0.2` | Location and microphone permission flows |
| HTTP | `http` `^1.6.0` for Mapbox; `dio` for the Bully Map API | Mapbox HTTP stays in feature services; authenticated backend calls share the API client |
| Place search | Mapbox Search Box API | `/search/searchbox/v1/*` via `LocationSearchService` |
| Reverse geocoding | Mapbox Geocoding v6 | `/search/geocode/v6/reverse` via `GeocodeService` |
| Routing | Mapbox Directions API v5 | Driving route and steps via `DirectionsService` |
| Turn-by-turn | Custom code, no Navigation SDK | `NavigationController`, HUD widgets, recorded audio |
| State management | No package | Static controller classes exposing `ValueNotifier`s |
| Routing (screens) | `go_router` `^18.1.3` | `StatefulShellRoute` for Home/Profile/Settings, plus Intro and Error |
| Local database | `drift` `^2.24.2`, `drift_flutter` `^0.2.4` | Backend-shaped SQLite cache (`Users`, `Profiles`, `Categories`, `Places`, `PlaceSubmissions`, `UserFavorites`, `UserHistories`, `UserPlaceSyncEntries`); schema v7 |
| DB codegen | `drift_dev` `^2.24.2`, `build_runner` `^2.4.15` (dev) | `*.g.dart`, schema exports, migration tests |
| Preferences | `shared_preferences` `^2.5.3` | Theme mode, voice language, voice id |
| Voice input | `speech_to_text` `^7.5.0` | Voice search in the map search bar |
| Audio playback | `audioplayers` `^6.8.1` | Pre-recorded navigation prompts |
| SVG assets | `flutter_svg` `^2.3.2` | Pins, navigation puck, map-style previews |
| IDs | `uuid` `^4.6.0` | Local primary keys and offline drafts (UUID v7) |
| Native bridge | `MethodChannel('bullymap/pip')` | Android picture-in-picture (`MainActivity.kt`) |
| Backend | ASP.NET Core Web API (.NET 11) in `../../backend/` | Server API for accounts, categories, places, place submissions, favorites, and history; client uses auth, profile, favorites, and history endpoints |

**Reality checks (do not assume otherwise):**

- State is **not** Riverpod or BLoC. `ThemeController`, `MapController`, `MapStyleController`, `NavigationController`, and `VoicePreferences` are static classes with `ValueNotifier`s; screens subscribe with `ValueListenableBuilder`/`ListenableBuilder`. Match this pattern ([§0.7](HUMAN_CODE_PROTECTION.md), Rule 2).
- HTTP is `http`, not `dio`. Mapbox API calls live in `data/services/` static methods; URLs and tokens never belong in widgets.
- `go_router` is already in use, not a proposal.
- Material widgets come from the standalone `material_ui` package; do not import `package:flutter/material.dart`.
- `cupertino_icons`, `path`, and `path_provider` are declared but have no direct imports in `lib/` or `test/` today.
- There is no analytics or ads SDK. The backend is an ASP.NET Core Web API in `../../backend/`; the Flutter client does not call it yet and keeps its data on device.
- Recorded voices are bundled assets, not text-to-speech. See [§4](PROJECT_STRUCTURE.md) for the asset layout.

Rule: **do not add a dependency without stating why** in the PR/commit message. Prefer the Flutter SDK or an existing dependency first.

### Backend API

- The server is an **ASP.NET Core Web API** on .NET 11 located at `../../backend/` (MVC controllers, JWT bearer authentication, EF Core + SQL Server). Its endpoints live under `/api/` and currently cover health, auth, categories, places, and place submissions.
- Before changing Flutter code that talks to the API, read [`../../backend/AGENTS.md`](../../backend/AGENTS.md) for the current endpoint contract and [`../../backend/Docs/DATABASE_DESIGN.md`](../../backend/Docs/DATABASE_DESIGN.md) for the target schema. Do not guess request or response shapes, and keep both sides in sync if a contract changes.
- The Flutter client is local-only today: profiles and advertised places live in the on-device Drift database. Backend integration is still pending. When it is added, put HTTP calls in `data/services/` ([§4](PROJECT_STRUCTURE.md)), keep URLs and tokens out of widgets, and align request/response models with the backend DTOs.
