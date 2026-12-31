[← Docs index](README.md)

# Project Structure

Feature-first layout. Use this section as the lookup map: find the file here before searching the repository. Never move or rename existing folders or files ([§0.2](HUMAN_CODE_PROTECTION.md)).

```
lib/
├── main.dart                            # startup: Mapbox token, restore prefs, runApp
├── app/
│   ├── app.dart                         # MaterialApp.router, light/dark themes
│   ├── router.dart                      # GoRouter, token gate, shell + routes
│   └── routes.dart                      # route path constants
├── core/
│   ├── config/env.dart                  # MAPBOX_ACCESS_TOKEN from --dart-define
│   ├── constants/app_assets.dart        # bundled asset paths
│   ├── services/
│   │   ├── location_service.dart        # one-shot position + services check
│   │   ├── pip_service.dart             # Android PiP MethodChannel bridge
│   │   └── voice_preferences.dart       # voice language/character notifiers
│   ├── theme/
│   │   ├── app_theme.dart               # AppTheme.light / AppTheme.dark facade
│   │   ├── light_theme.dart
│   │   ├── dark_theme.dart
│   │   └── theme_controller.dart        # ValueNotifier<ThemeMode> + persistence
│   └── utils/svg_utils.dart             # SVG -> PNG bytes for map annotations
├── data/                                # data shared by more than one feature
│   ├── datasources/local/
│   │   ├── app_database.dart            # Drift DB, schema v7, migration, queries
│   │   ├── app_database_v4_to_v5.dart   # one-time normalized backfill
│   │   ├── app_database_v5_to_v6.dart   # normalized saved-location migration
│   │   ├── app_database.g.dart          # GENERATED: never edit
│   │   ├── app_database.steps.dart      # GENERATED migrations: never edit
│   │   ├── place_dao.dart               # Places and Categories
│   │   ├── profile_dao.dart             # Users and Profiles
│   │   ├── user_favorite_dao.dart       # UserFavorites
│   │   ├── user_history_dao.dart        # UserHistories
│   │   └── user_place_sync_dao.dart     # Sync outbox and guarded remote writes
│   ├── models/
│   │   ├── categories.dart              # Categories Drift table
│   │   ├── category_seeds.dart          # Existing category codes and labels
│   │   ├── places.dart                  # Places Drift table
│   │   ├── place_submissions.dart       # PlaceSubmissions Drift table
│   │   ├── profiles.dart                # Profiles Drift table
│   │   ├── users.dart                   # Users Drift table
│   │   ├── user_favorites.dart          # UserFavorites Drift table
│   │   ├── user_histories.dart          # UserHistories Drift table
│   │   ├── user_place_sync_entries.dart # Local sync outbox table
│   │   ├── remote_favorite.dart         # Favorite API response model
│   │   ├── remote_history.dart          # History API response model
│   │   ├── remote_place.dart            # Shared server place snapshot
│   │   ├── user_place_sync_target.dart  # Local/API target selection
│   │   ├── enums/                       # UserRole, PlaceSubmissionStatus, PlaceSource, sync operations
│   │   ├── profile.dart                 # Profile domain model
│   │   └── user_place.dart              # Resolved favorite/history display entry
│   ├── services/
│   │   ├── user_places_api.dart         # Favorites/history HTTP contract
│   │   └── user_places_sync_service.dart # Outbox drain, upload, pull, retries
│   └── repositories/
│       ├── place_repository.dart        # Local advertised places
│       ├── preferences_repository.dart  # shared_preferences keys
│       ├── profile_repository.dart
│       └── user_places_repository.dart  # Local writes plus sync outbox entries
├── features/
│   ├── error/presentation/screens/
│   │   ├── no_mapbox_token_screen.dart
│   │   └── not_found_screen.dart
│   ├── home/                            # map, search, navigation, advertised places
│   │   ├── controllers/
│   │   │   ├── map_controller.dart          # camera, pins, style, location
│   │   │   ├── map_style_controller.dart    # style options + persistence
│   │   │   └── navigation_controller.dart   # route, steps, ETA, reroute, voice
│   │   ├── data/
│   │   │   ├── models/
│   │   │   │   ├── location_suggestion.dart
│   │   │   │   ├── navigation_route.dart
│   │   │   │   ├── navigation_step.dart
│   │   │   │   └── pinned_location.dart
│   │   │   ├── repositories/map_style_repository.dart
│   │   │   └── services/
│   │   │       ├── directions_service.dart
│   │   │       ├── geocode_service.dart
│   │   │       ├── location_search_service.dart
│   │   │       ├── navigation_voice_service.dart
│   │   │       └── search_session.dart
│   │   └── presentation/
│   │       ├── screens/
│   │       │   ├── advertise_location_screen.dart
│   │       │   └── home_screen.dart
│   │       └── widgets/                     # map, search bar/sheets, chips, styles, HUD, FABs
│   ├── intro/presentation/screens/intro_screen.dart
│   ├── profile/presentation/
│   │   ├── models/profile_view_data.dart
│   │   ├── screens/
│   │   │   ├── edit_profile_screen.dart
│   │   │   └── profile_screen.dart
│   │   └── widgets/                         # cards, avatar, state views, discard dialog
│   └── settings/presentation/
│       ├── screens/settings_screen.dart
│       └── widgets/                         # about, feedback, card, theme tile, voice
└── widgets/                                 # widgets shared by 2+ features
    ├── app_bottom_navigation.dart
    ├── main_navigation_scaffold.dart        # shell; hides nav during navigation
    ├── navigation_floating_buttons.dart
    └── theme_switch.dart

assets/
├── audio/
│   ├── english/david/...                 # recorded maneuver prompts
│   ├── english/yas/...
│   └── cebuano/jam/...
└── images/map/                           # pins, puck, style previews (SVG)

test/                                     # mirrors lib/, plus test/drift migrations
drift_schemas/app_database/               # exported Drift schema v1–v7
android/, ios/                            # native projects (Android PiP in MainActivity.kt)
docs/                                     # these docs + performance notes
```

## Find it fast

`...` in this table means `lib/features/home/`.

| I need to change... | Start at |
|---|---|
| App startup, Mapbox token wiring | `lib/main.dart`, `lib/core/config/env.dart` |
| Routes, bottom-nav shell, token gate | `lib/app/router.dart`, `lib/app/routes.dart`, `lib/widgets/main_navigation_scaffold.dart` |
| Home screen layout, sheets, overlays | `lib/features/home/presentation/screens/home_screen.dart` and `.../presentation/widgets/` |
| Map camera, pins, annotations, style reload | `lib/features/home/controllers/map_controller.dart`, `.../presentation/widgets/main_map.dart` |
| Map style choices and persistence | `.../controllers/map_style_controller.dart`, `.../data/repositories/map_style_repository.dart` |
| Search suggestions, place details, caching | `.../data/services/location_search_service.dart`, `.../data/services/search_session.dart` |
| Reverse geocoding a pin | `.../data/services/geocode_service.dart` |
| Fetching a driving route | `.../data/services/directions_service.dart`, `.../data/models/navigation_route.dart` |
| Turn-by-turn, ETA, rerouting | `.../controllers/navigation_controller.dart`, `.../presentation/widgets/navigation_hud.dart` |
| Voice prompt audio and voice choice | `.../data/services/navigation_voice_service.dart`, `lib/core/services/voice_preferences.dart`, `assets/audio/` |
| Android picture-in-picture | `lib/core/services/pip_service.dart`, `android/app/src/main/kotlin/com/example/bullymap/MainActivity.kt` |
| Profile read/write and edit form | `lib/features/profile/`, `lib/data/repositories/profile_repository.dart` |
| Advertised/custom places | `lib/features/home/presentation/screens/advertise_location_screen.dart`, `lib/data/repositories/place_repository.dart` |
| DB schema, queries, migrations | `lib/data/datasources/local/app_database.dart`, `drift_schemas/`, `test/drift/` |
| Theme colors and modes | `lib/core/theme/` |
| Settings sections | `lib/features/settings/presentation/` |
| Shared bottom nav, back buttons, theme switch | `lib/widgets/` |
| Tests | `test/` mirrors `lib/`; DB tests in `test/drift/` |

## Where new code goes

| What | Where |
|---|---|
| New screen | `features/<feature>/presentation/screens/<name>_screen.dart` |
| Widget used by one feature | `features/<feature>/presentation/widgets/` |
| Widget used by 2+ features | `widgets/` |
| Feature controller / state | `features/<feature>/controllers/` (match the static controller + `ValueNotifier` pattern; app-wide theme state stays in `core/theme/`) |
| Feature model | `features/<feature>/data/models/` |
| Feature repository | `features/<feature>/data/repositories/` |
| Mapbox / HTTP / SDK service | `features/<feature>/data/services/` (HTTP stays out of widgets) |
| Shared model, repository, datasource | `data/models/`, `data/repositories/`, `data/datasources/` |
| Location / permission / PiP / voice preferences | `core/services/` |
| Build-time config (Mapbox token) | `core/config/` (`env.dart`) |
| Constants | `core/constants/` |
| Pure helper function | `core/utils/` |
| New route | `app/routes.dart` + `app/router.dart` (existing human files: propose the snippet, do not edit, [§0.5](HUMAN_CODE_PROTECTION.md)) |
| New DB table/column | `data/models/` plus `data/datasources/local/app_database.dart` (migration), then regenerate ([§6](COMMANDS.md)) |

## Dependency rules

- Direction: `presentation → controllers → data/services, data/repositories → datasources`. Feature-specific data lives under that feature; only data used by 2+ features goes in `lib/data/`.
- HTTP, JSON parsing, and tokens stay in `data/services/` and `core/config/`. Widgets call controllers, services, or repositories; they never build `Uri.https` or call `jsonDecode`.
- Features do not import each other's folders. Existing seams to know about (do not copy them): `data/repositories/place_repository.dart` imports `features/home/data/models/pinned_location.dart`, and `widgets/main_navigation_scaffold.dart` listens to `NavigationController`. Put new shared code in `lib/data`, `lib/core`, or `lib/widgets`.
- There is no `domain/` layer and no `shared/` folder. There is no Riverpod/BLoC; follow the static-controller pattern in [§2](TECH_STACK.md).
- Generated files (`*.g.dart`, `*.steps.dart`, `GeneratedPluginRegistrant.*`) are never edited by hand.
- Authentication and the backend are the ASP.NET Core Web API in `../../backend/` ([§2](TECH_STACK.md)). The Flutter client is local-only today: profile and advertised places stay in the on-device Drift database until client integration is added.
