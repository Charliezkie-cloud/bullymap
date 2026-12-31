# AGENTS.md — Bully Map (Flutter, iOS + Android)

Instructions for AI coding agents (Claude Code, Codex, Cursor, etc.) and human contributors.
Read this fully before changing code. If this file conflicts with a direct user instruction, follow the user and flag the conflict.

> Items marked **[TBD]** are undecided. Do not invent an answer — ask the maintainer or propose options.

---

## 0. STRICT RULE — Human Code Is Protected

**Existing code is human-owned. AI/CLI agents MUST NOT modify it unless explicitly authorized. This section overrides every other section and every agent default behavior ("be proactive", "fix while you're here", "clean up", etc.).**

### 0.1 Definitions

- **Human code:** any file or line that existed in the repository before the agent's current task started, or that was written or edited by a human at any time. When unsure, it is human code.
- **Agent code:** a file the agent created itself during the current task, tracked in the current branch's diff as a *new* file (`git status` shows `A`/`??`).
- **Explicit authorization:** the user's message names the file(s) or function(s) to change, or says plainly "edit/modify/refactor `<path>`". General requests like "improve the app" or "fix the bug" are **not** authorization to touch unrelated files.

### 0.2 Hard rules (no exceptions without explicit authorization)

1. **Do not edit, rename, move, delete, reformat, or reorder** any existing file or any line in it.
2. **Do not refactor, "clean up", rename symbols, fix lints/typos, update imports, or run auto-formatters** on existing files. `dart format .`, `dart fix --apply`, and IDE "organize imports" are **forbidden on human code**. Format only files you created, by explicit path.
3. **Do not change** `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, Gradle files, `Podfile`, `Info.plist`, `AndroidManifest.xml`, CI configs, or any env/config file, unless the user asks for that exact change. If a new feature needs a dependency or native config, **stop and propose the exact diff; do not apply it.**
4. **Do not modify tests** to make them pass. If a test fails against human code, report it; do not edit the test or the code.
5. **Do not overwrite files.** Writing to a path that already exists = modification. Check existence first; if it exists, stop.
6. **Do not run destructive or history-changing git commands:** `git checkout -- <file>`, `git restore`, `git reset --hard`, `git clean`, `git stash` (on others' work), `git rebase`, `git commit --amend`, force-push. Do not commit or push at all unless asked.
7. **Do not delete** human files, comments, TODOs, or commented-out code. They may be intentional.
8. **Do not "fix" things you were not asked to fix.** Report them instead (see 0.4).

### 0.3 What agents MAY do by default

- **Read** any file.
- **Create new files** in appropriate locations (e.g. a new feature folder). New files must not collide with existing paths.
- **Edit files you created in the current task.**
- **Propose changes** as a unified diff or snippet in chat, for the human to apply.
- Run **read-only commands**: `dart analyze <path>`, `flutter analyze`, `flutter test`, `git status`, `git diff`, `git log`.

### 0.4 When a change to human code seems necessary

Stop. Do **not** edit. Respond with:

1. **File and lines** that would need to change.
2. **Why** it is necessary (what breaks without it).
3. **Exact proposed diff.**
4. **Smaller alternatives** that avoid touching human code (adapter, wrapper, new file, extension method).

Wait for explicit approval. Approval applies **only** to the files and changes named, not to the rest of the task.

### 0.5 Minimal-integration pattern

When new code must connect to human code, prefer **additive** wiring:

- New file + one-line registration proposed to the human, instead of rewriting the existing file.
- Wrapper/adapter/extension around existing classes instead of modifying them.
- New provider/route/entry added by the human from your proposed snippet.

### 0.6 Human-owned markers

Code marked with any of these is **locked**, even if the user authorized broader edits. Agents must ask again before touching it:

```dart
// HUMAN-OWNED: do not modify without explicit approval
// @protected
```

### 0.7 Strict Code Rules (apply to all code the agent writes)

**Rule 1 — No over-engineering.**

- Write the simplest code that meets the request. Plain widgets and plain functions first.
- No abstractions, interfaces, base classes, generics, factories, mixins, or design patterns until there is a second real use. Three similar lines beat a premature helper.
- No speculative features, config flags, extension points, or "future-proofing". Build only what was asked.
- No extra files, classes, or layers beyond what the feature needs. The folder layout in §4 is a guide, not a requirement: create a folder only when it has something to put in it.
- No new dependencies (see §2).
- If complexity is truly needed, justify it in one sentence in your reply before writing it.

**Rule 2 — Be consistent with the existing human code.**

- Before writing, read the neighboring files in the same feature/folder. Match their naming, structure, state-management approach, error handling, widget style, import style, and formatting.
- Do not introduce a new pattern, library, or style when the codebase already has one for that job.
- If human code differs from the conventions in §7, **follow the human code** and mention the difference in your reply. Do not "fix" it (see §0.2).
- If existing code is internally inconsistent, follow the pattern most used in that folder and say which one you picked.
- Match the existing naming of files, classes, providers, routes, and tests.

**Rule 3 — No over-commenting.**

- Code should explain itself through clear names. Comment only the **why** that the code cannot show: a non-obvious decision, a workaround (with the reason), a platform quirk, a gotcha.
- Do not comment what the code does. No `// set state`, `// loop through items`, `// returns the value`.
- No section banners, no divider lines, no docstring on every function, no docs on trivial or private members.
- No commented-out code. No `TODO`/`FIXME` unless asked. No attribution or changelog comments ("added by AI", "updated for X").
- Match the comment density and style of the surrounding human code. If it has few comments, you have few comments.

Bad/Good code examples for these rules and for control flow: see **§14**.

---

### 0.8 Verification before finishing (mandatory)

Before reporting a task as done, the agent MUST run and report:

```bash
git status --short          # only new (A / ??) files expected, unless authorized
git diff --stat             # must show no changes to existing files, unless authorized
```

If `git diff --stat` shows any existing file modified without authorization: **revert only your own change to that file, tell the user exactly what happened, and do not continue.** Never hide or minimize such a violation.

### 0.9 Enforcement (maintainers: set this up, do not rely on this file alone)

This file is advisory; agents can ignore instructions. Back it with tooling:

- **Claude Code:** add `permissions.deny` / `ask` rules in `.claude/settings.json` for `Edit`/`Write` on existing paths (e.g. `lib/**`, `android/**`, `ios/**`, `pubspec.yaml`) and require approval for `Bash(git commit:*)`, `Bash(git push:*)`, `Bash(dart format:*)`, `Bash(dart fix:*)`.
- **Git:** work on a dedicated `agent/<task>` branch; review `git diff main` before merging. Use a `pre-commit` hook that blocks commits modifying protected paths.
- **GitHub:** `CODEOWNERS` assigning protected paths to the human maintainers, plus branch protection requiring review on `main`.
- Optionally make human code read-only at the OS level for the agent's session (`chmod -R a-w lib/` then re-enable manually).

---

## 1. Project Overview

Bully Map is a geolocation/navigation app built with **Flutter** for **iOS and Android**. It is a ground-up rebuild of a previous native Kotlin (Android-only) app. **Do not port or copy code from the legacy Kotlin project**; use it only as a rough feature reference.

The product differentiator is the voice guidance: pre-recorded clips that bully the user, bundled in English (David, Yas) and Cebuano (Jam) packs. Map rendering, search, and routing use Mapbox; turn-by-turn guidance, rerouting, and voice playback are custom app code.

Server-side features (accounts, categories, places, place submissions) are provided by the **ASP.NET Core Web API** in `../backend/`; the Flutter client calls it for sign-up, sign-in, profile reads/updates, and two-way favorites/history sync. Other data stays on device. See §2 for the backend API rules and `../backend/AGENTS.md` for the backend agent instructions.

**Screens and features in the codebase today:**

| Feature | What it does |
|---|---|
| Intro (`features/intro`) | Entry route after the Mapbox token check. Placeholder content today; leads to Home. |
| Home (`features/home`) | Full-screen Mapbox map: live location, recenter/compass, style picker, text and voice search, category chips, pin details, and an "advertise location" form saved to the local database. |
| Navigation (`features/home`) | In-app driving mode on the Home map: Directions API route, route line, HUD with ETA, step tracking, off-route reroute, and voice prompts. Picture-in-picture HUD on Android. |
| Profile (`features/profile`) | Profile card and edit form (name, contact, address), stored on device when signed out and synced with the backend profile when signed in. Loading, empty, and error states; setting up a first profile starts sign-up. |
| Auth (`features/auth`) | Two-step email/password registration with profile details, sign-in against the backend, JWT session restore, and sign-out. |
| Settings (`features/settings`) | Appearance (System/Light/Dark), voice language and character, About, and Feedback. Tagalog is listed but has no recorded lines yet. |
| Error (`features/error`) | Missing-Mapbox-token screen and not-found screen. |

**Maintainers:** Charles Henry M. Tinoy Jr. (lead), Zechariah Etcuban.
**Client owns:** Mapbox account, Apple Developer account, Google Play Console account **[TBD: confirm]**.

---

## 2. Tech Stack

Versions are the constraints declared in `pubspec.yaml`; `pubspec.lock` has the resolved versions.

| Concern | Package / choice | Used for |
|---|---|---|
| Framework | Flutter (stable) | iOS + Android from one codebase. Dart SDK `^3.13.7`; lock requires Flutter `>=3.47.0` |
| Lints | `flutter_lints` `^6.0.0` (dev) | `analysis_options.yaml` |
| Material UI | `material_ui` `^1.13.0` | MaterialApp, Material widgets, themes. Import from `package:material_ui/material_ui.dart`, not `package:flutter/material.dart` |
| Maps | `mapbox_maps_flutter` `^3.34.2` | Map render, camera, annotations, map styles |
| Location | `geolocator` `^14.1.2` | Last-known/current position and the navigation position stream |
| Permissions | `permission_handler` `^13.0.2` | Location and microphone permission flows |
| HTTP | `http` `^1.6.0` for Mapbox; `dio` `^5.11.1` for the Bully Map API | Mapbox HTTP calls stay in feature services; authenticated backend calls share `lib/core/network/api_client.dart` |
| Secure storage | `flutter_secure_storage` `^11.2.0` | JWT, expiry, and backend user id; never passwords or profile data |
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
| Backend | ASP.NET Core Web API (.NET 11) in `../backend/` | Server API for accounts, categories, places, place submissions, favorites, and history; Flutter calls auth, profile, favorites, and history endpoints |

**Reality checks (do not assume otherwise):**

- State is **not** Riverpod or BLoC. `ThemeController`, `MapController`, `MapStyleController`, `NavigationController`, and `VoicePreferences` are static classes with `ValueNotifier`s; screens subscribe with `ValueListenableBuilder`/`ListenableBuilder`. Match this pattern (§0.7, Rule 2).
- Mapbox HTTP is `http`; the authenticated Bully Map API uses a shared Dio client in `lib/core/network/`. URLs and tokens never belong in widgets.
- `go_router` is already in use, not a proposal.
- Material widgets come from the standalone `material_ui` package; do not import `package:flutter/material.dart`.
- `cupertino_icons`, `path`, and `path_provider` are declared but have no direct imports in `lib/` or `test/` today.
- There is no analytics or ads SDK. The backend is an ASP.NET Core Web API in `../backend/`; the Flutter client calls it for sign-up, sign-in, backend profile reads/updates, and two-way favorites/history sync. Other data remains on device.
- Recorded voices are bundled assets, not text-to-speech. See §4 for the asset layout.

Rule: **do not add a dependency without stating why** in the PR/commit message. Prefer the Flutter SDK or an existing dependency first.

### Backend API

- The server is an **ASP.NET Core Web API** on .NET 11 located at `../backend/` (MVC controllers, JWT bearer authentication, EF Core + SQL Server). Its endpoints live under `/api/` and currently cover health, auth, categories, places, and place submissions.
- Before changing Flutter code that talks to the API, read `../backend/AGENTS.md` for the current endpoint contract and `../backend/Docs/DATABASE_DESIGN.md` for the target schema. Do not guess request or response shapes, and keep both sides in sync if a contract changes.
- The Flutter client uses `/api/auth/register`, `/api/auth/login`, `/api/profiles/{userPublicId}`, `/api/favorites`, and `/api/history`. A signed-in profile is read and updated through the API with a local Drift cache. Signed-in favorites and history are local-first with a Drift outbox and two-way sync; signed-out profiles, advertised places, and local-only places stay on device. Keep HTTP calls in data services, keep URLs and tokens out of widgets, and align request/response models with the backend DTOs. Local user rows use generated IDs distinct from the authenticated account's public ID; never substitute one for the other in API paths or sync state.

---

## 3. Environment Setup

This project does not use FVM and has no `.fvmrc`. Use **Flutter 3.47.9 stable (Dart 3.13.7)**, the toolchain recorded in `README.md`; `pubspec.lock` enforces Dart `>=3.13.7` and Flutter `>=3.47.0`.

```bash
flutter --version                         # confirm the toolchain
flutter pub get
flutter doctor -v
flutter run --dart-define-from-file=.env  # token, see §5
```

Platform requirements:

- **Android:** JDK 17, Android SDK, device or emulator with Google Play services. `compileSdk = 37`; `minSdk` uses the Flutter default (README lists Android 7.0 / API 24). Check the current `mapbox_maps_flutter` requirement before changing either. Picture-in-picture needs `android:supportsPictureInPicture="true"` (already in the manifest).
- **iOS:** macOS + Xcode, CocoaPods for the plugin pods, deployment target 15.0. `Info.plist` already declares `NSLocationWhenInUseUsageDescription` and `NSMicrophoneUsageDescription` (used by voice search). Use a real device for reliable location testing.
- Never commit `build/`, `Pods/`, `.gradle/`, `.idea/`, `.dart_tool/`, or `.env`.

---

## 4. Project Structure

Feature-first layout. Use this section as the lookup map: find the file here before searching the repository. Never move or rename existing folders or files (§0.2).

```
lib/
├── main.dart                            # startup: Mapbox token, restore prefs, runApp
├── app/
│   ├── app.dart                         # MaterialApp.router, light/dark themes
│   ├── router.dart                      # GoRouter, token gate, shell + routes
│   └── routes.dart                      # route path constants
├── core/
│   ├── auth/auth_session.dart           # JWT-backed signed-in state
│   ├── config/env.dart                  # Mapbox and API values from --dart-define
│   ├── constants/app_assets.dart        # bundled asset paths
│   ├── network/                         # Dio client, auth interceptor, token store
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
│   │   ├── user_place_sync_entries.dart # Sync outbox table
│   │   ├── user_place_sync_target.dart  # Local/API target selection
│   │   ├── enums/                       # UserRole, PlaceSubmissionStatus, PlaceSource, sync operations
│   │   ├── profile.dart                 # Profile domain model
│   │   ├── profile_json.dart            # Profile request/response mapping
│   │   └── user_place.dart              # Resolved favorite/history display entry
│   ├── services/
│   │   ├── user_places_api.dart         # Favorites/history HTTP contract
│   │   └── user_places_sync_service.dart # Outbox drain, upload, pull, retries
│   └── repositories/
│       ├── place_repository.dart        # Local advertised places
│       ├── preferences_repository.dart  # shared_preferences keys
│       ├── profile_repository.dart
│       └── user_places_repository.dart  # Favorites and history reads/writes
├── features/
│   ├── auth/                            # sign-up, sign-in, auth API/repository, screens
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
│   ├── profile/
│   │   ├── data/services/profile_api.dart   # authenticated profile reads/updates
│   │   └── presentation/
│   │       ├── models/profile_view_data.dart
│   │       ├── screens/
│   │       │   ├── edit_profile_screen.dart
│   │       │   └── profile_screen.dart
│   │       └── widgets/                     # cards, avatar, state views, account action, discard dialog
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

### Find it fast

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
| Favorites/history sync | `lib/data/services/user_places_sync_service.dart`, `lib/data/datasources/local/user_place_sync_dao.dart` |
| DB schema, queries, migrations | `lib/data/datasources/local/app_database.dart`, `drift_schemas/`, `test/drift/` |
| Theme colors and modes | `lib/core/theme/` |
| Settings sections | `lib/features/settings/presentation/` |
| Shared bottom nav, back buttons, theme switch | `lib/widgets/` |
| Tests | `test/` mirrors `lib/`; DB tests in `test/drift/` |

### Where new code goes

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
| New route | `app/routes.dart` + `app/router.dart` (existing human files: propose the snippet, do not edit, §0.5) |
| New DB table/column | `data/models/` plus `data/datasources/local/app_database.dart` (migration), then regenerate (§6) |

### Dependency rules

- Direction: `presentation → controllers → data/services, data/repositories → datasources`. Feature-specific data lives under that feature; only data used by 2+ features goes in `lib/data/`.
- HTTP, JSON parsing, and tokens stay in `data/services/` and `core/config/`. Widgets call controllers, services, or repositories; they never build `Uri.https` or call `jsonDecode`.
- Features do not import each other's folders. Existing seams to know about (do not copy them): `data/repositories/place_repository.dart` imports `features/home/data/models/pinned_location.dart`, and `widgets/main_navigation_scaffold.dart` listens to `NavigationController`. Put new shared code in `lib/data`, `lib/core`, or `lib/widgets`.
- There is no `domain/` layer and no `shared/` folder. There is no Riverpod/BLoC; follow the static-controller pattern in §2.
- Generated files (`*.g.dart`, `*.steps.dart`, `GeneratedPluginRegistrant.*`) are never edited by hand.
- Authentication and the backend are the ASP.NET Core Web API in `../backend/` (§2). The Flutter client calls auth, profile, favorites, and history endpoints; other data remains local until those integrations are added.

---

## 5. Secrets & Configuration (CRITICAL)

The previous app stored its Mapbox token in a committed XML file. **Do not repeat that.**

- **Public Mapbox token (`pk.`)** — injected at build time via `--dart-define-from-file`. Not hardcoded in Dart, XML, plist, or Gradle files.
- **Secret Mapbox token (`sk.`)** — never in the repo, never in app code, never in the app bundle. If the build tooling needs it (check current Mapbox docs; recent SDK versions may not), keep it in the developer's local `~/.gradle/gradle.properties` (Android) and `~/.netrc` (iOS) only.
- The token file is `.env` in the project root: `MAPBOX_ACCESS_TOKEN=pk...` plus `API_BASE_URL=https://...`. It is **gitignored** (`*.env` in `.gitignore`) and is never committed. Pass it with `--dart-define-from-file=.env` (see §3 and §6).
- `Env.mapBoxAccessToken` in `core/config/env.dart` reads `String.fromEnvironment('MAPBOX_ACCESS_TOKEN')`. `main.dart` gives it to `MapboxOptions`; `app/router.dart` gates the routes on a non-empty `pk` value and shows `NoMapboxTokenScreen` otherwise.
- `Env.apiBaseUrl` reads `String.fromEnvironment('API_BASE_URL')` and must be an absolute HTTPS URL. Sign-up and sign-in are unavailable when it is missing. JWTs and their expiry live only in platform secure storage, never in `.env`, source, prefs, or logs.
- Restrict the public token in the Mapbox dashboard (URL/bundle ID restrictions where supported) and keep scopes minimal.
- If a secret is ever committed: treat it as leaked, rotate it, then clean history. Do not just delete the file.
- Agents: never print, log, or paste token values into chat, commits, or issues.

---

## 6. Commands

```bash
flutter pub get

# After changing Drift tables or the schema
dart run build_runner build --delete-conflicting-outputs

# Fast loop: after each edit, scope to the paths you changed
dart analyze <changed paths>              # e.g. lib/features/home/
dart format <changed paths>
flutter test <test file>                  # e.g. test/features/home/

# Full gates: before a PR, or when the task spans many folders
flutter analyze                           # must pass with zero issues
dart format --set-exit-if-changed .       # must pass
flutter test                              # unit + widget tests
flutter run --dart-define-from-file=.env

# Release builds (never commit outputs)
flutter build appbundle --release --dart-define-from-file=.env
flutter build ipa --release --dart-define-from-file=.env
```

During the edit loop, analyze and format **only what you changed**: `dart analyze <changed paths>` and `dart format <changed paths>`. Run full `flutter analyze` and `dart format --set-exit-if-changed .` only before a PR or when the task spans many folders; scoped analysis misses breakage in files that import your changed file. Before declaring any task done, run the full gates.

`flutter test` covers the unit and widget tests. There is no `integration_test/` directory yet; once one is added, `flutter test integration_test` needs a device or emulator. If you could not run something (no device, no macOS), **say so explicitly** instead of implying it passed.

---

## 7. Code Conventions

- Follow `flutter_lints` (or stricter) in `analysis_options.yaml`. No `// ignore` without a comment explaining why.
- Prefer `const` constructors; small widgets over deep `build()` methods; no business logic in widgets.
- Naming follows §7.1. One primary public class per file.
- Use `async/await`; handle every failure path. No empty `catch`. Return typed failures from repositories, show user-friendly messages in UI.
- Always dispose controllers, stream subscriptions, and Mapbox map/annotation managers.
- No hardcoded user-facing strings in widgets once localization is set up **[TBD: languages]**.
- No hardcoded URLs. The legacy app hardcoded an ads video URL; any remote asset URL goes in config.
- Keep functions small. Favor the simplest solution; justify any added abstraction in the PR.

### 7.1 Naming Conventions

Dart uses camelCase for most names. Follow the official [Effective Dart: Style](https://dart.dev/effective-dart/style). If existing human code names something differently, match the human code (§0.7, Rule 2) and do not rename it (§0.2).

| Element         | Convention                 | Example             |
| --------------- | -------------------------- | ------------------- |
| Variables       | lowerCamelCase             | `userName`          |
| Classes         | UpperCamelCase             | `UserProfile`       |
| Methods         | lowerCamelCase             | `getUser()`         |
| Functions       | lowerCamelCase             | `calculateTotal()`  |
| Constants       | lowerCamelCase             | `maxRetries`        |
| Enums           | UpperCamelCase             | `UserRole`          |
| Enum values     | lowerCamelCase             | `adminUser`         |
| Typedefs        | UpperCamelCase             | `UserCallback`      |
| Mixins          | UpperCamelCase             | `LoggerMixin`       |
| Extensions      | UpperCamelCase             | `StringExtensions`  |
| Parameters      | lowerCamelCase             | `userId`            |
| Private members | `_lowerCamelCase`          | `_userName`         |
| Files           | lowercase_with_underscores | `user_profile.dart` |
| Folders         | lowercase_with_underscores | `user_management`   |

#### Examples

Variables and constants

```dart
String userName = 'Charlie';
int userAge = 20;

final emailAddress = 'user@gmail.com';
const maxLoginAttempts = 5;
```

Classes

```dart
class UserProfile {
  String userName;
  int userAge;

  UserProfile(this.userName, this.userAge);

  void updateProfile() {
    print('Profile updated');
  }
}
```

Private variables and methods. A leading `_` makes a declaration private to its Dart library.

```dart
class AuthenticationService {
  String _accessToken = '';

  void _refreshToken() {
    print('Refreshing token');
  }
}
```

Enums

```dart
enum UserRole {
  admin,
  moderator,
  regularUser,
}
```

Functions

```dart
double calculateTotal(double price, int quantity) {
  return price * quantity;
}
```

#### File naming

Use `snake_case` (lowercase with underscores). The file name matches its main class.

✅ Good:

```
user_profile.dart
authentication_service.dart
home_screen.dart
theme_provider.dart
```

❌ Bad:

```
UserProfile.dart
userProfile.dart
AuthenticationService.dart
```

#### Bully Map examples

Names and paths follow §4.

```
features/home/presentation/screens/home_screen.dart          -> class HomeScreen
features/home/presentation/widgets/recenter_button.dart      -> class RecenterButton
features/settings/presentation/screens/settings_screen.dart  -> class SettingsScreen
data/repositories/place_search_repository.dart               -> class PlaceSearchRepository
core/services/location_service.dart                          -> class LocationService
```

#### Rules to remember

- Classes, enums, typedefs, mixins, extensions = `UpperCamelCase`.
- Variables, parameters, functions, methods, constants, enum values = `lowerCamelCase`.
- Files and folders = `snake_case`.
- Private declarations = `_name`. Do not use a leading `_` on identifiers that are not private.
- No `SCREAMING_SNAKE_CASE` for new constants.
- Use descriptive names. Avoid abbreviations, except widely understood ones (`id`, `url`, `api`, `http`, `json`, `ui`).
- Capitalize acronyms longer than two letters like normal words: `HttpClient`, `MapboxApi`, not `HTTPClient`, `MapboxAPI`.
- Booleans read as a state or question: `isLoading`, `hasPermission`, not `loading`, `permission`.

---

## 8. Maps & Location Rules

Highest-risk area of the app (battery, privacy, cost, platform differences).

- **Cost control:** Mapbox bills per map load, API request, and monitored user. Do not add polling, per-keystroke search without **debounce (≥300 ms)**, or repeated route requests. Cache results where safe. Any new Mapbox product (Search, Directions, Navigation) must be flagged to the maintainer before use because it changes the bill.
- **Permissions:** request location *in context* and explain why before the system prompt; handle all states: granted, denied, denied-forever, services off, and iOS "approximate location".
- **Background location is out of scope** unless explicitly requested. Do not add background modes or `ACCESS_BACKGROUND_LOCATION` without approval (store-review and privacy impact).
- **Battery:** stop location streams when the screen is not visible; choose accuracy/distance-filter deliberately.
- **Platform parity:** test every map/location change on both Android and iOS. Do not assume behavior is identical.
- **Offline:** no offline maps in MVP **[TBD]**. Handle no-network gracefully (clear message, no crash).

Native config touchpoints (edit carefully, keep both in sync):

- Android: `android/app/src/main/AndroidManifest.xml` (location permissions, internet)
- iOS: `ios/Runner/Info.plist` (`NSLocationWhenInUseUsageDescription` with a clear, honest reason), deployment target, Podfile

---

## 9. Testing

- **Unit tests:** controllers, repositories, mappers (mock the network and location service).
- **Widget tests:** each screen's key states (loading, success, error, permission denied).
- **Integration tests:** not present yet (`integration_test/` does not exist). When added, cover Intro → permission → map → search → navigation happy path.
- Map rendering itself is not unit-testable; where logic needs testing without the SDK, isolate the Mapbox calls behind a small wrapper. Do not add the wrapper by default (§0.7, Rule 1).
- Bug fix = add a regression test when feasible.

---

## 10. Git & Workflow

- Branches: `main` (releasable), `feat/<name>`, `fix/<name>`, `chore/<name>`.
- Commits: Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`).
- Small, focused PRs. One concern per PR. Describe what changed, why, and how it was tested (platform + device).
- Do not force-push `main`. Do not rewrite shared history.
- A real Git repository is mandatory for this project: full history, tags per release.
- Version in `pubspec.yaml` follows `MAJOR.MINOR.PATCH+BUILD`; bump per store release and tag it.

---

## 11. Agent Rules (Do / Don't)

**Do**

- Read relevant files before editing; match existing patterns.
- State assumptions and open questions up front for anything marked **[TBD]**.
- Warn about bugs, scaling, cost, security, or tech-debt risks you notice, even if not asked.
- Keep diffs minimal and scoped to the task.
- Follow **§0 (Human Code Is Protected)** first. When §0 and any other rule conflict, §0 wins.
- Report what you ran and what you could not verify.

**Don't**

- Commit secrets, keystores, `google-services.json`/`GoogleService-Info.plist` (if ever added), `key.properties`, `.p12`, `.jks`, or provisioning profiles.
- Add dependencies, Mapbox products, background location, analytics, or ad SDKs without approval.
- Modify existing human code at all without explicit authorization (§0).
- Refactor unrelated code or reformat whole files in a feature PR.
- Edit generated files (`*.g.dart`, `*.freezed.dart`, `GeneratedPluginRegistrant.*`) by hand.
- Disable lints, skip tests, or silence errors to make a build pass.
- Copy code from the legacy Kotlin app.
- Run destructive commands (`git reset --hard`, `flutter clean` is fine; deleting directories outside the repo is not) without asking.

---

## 12. Release & Store Notes

- **Android:** signed App Bundle (`.aab`); upload keystore stored outside the repo, backed up securely, owned by the client's organization or documented handover **[TBD]**.
- **iOS:** needs Apple Developer account, bundle ID, signing/provisioning, App Privacy ("nutrition label") answers, and a justified location-usage string.
- **Privacy:** publish a privacy policy covering location data before store submission. Collect the minimum; no location leaves the device unless a feature requires it. The ASP.NET Core Web API in `../backend/` stores accounts, places, and place submissions server-side, so update the policy for those flows before shipping client integration. Analytics remain **[TBD]**.
- Account ownership (Mapbox, Play Console, App Store Connect) must stay with the **client**, not individual developers.

---

## 13. Open Decisions [TBD]

1. State management: the app uses static controllers + `ValueNotifier` (no Riverpod/BLoC), and `go_router` is in use. Decide whether to keep that pattern or adopt a package; until then, match the existing pattern (§2, §0.7 Rule 2).
2. Navigation depth: the current implementation is Directions API + custom UI. Decide whether to move to the Mapbox Navigation SDK (higher cost, more native work).
3. Backend integration: registration, sign-in, profile read/update, and favorites/history sync are connected (see §2 and `../backend/AGENTS.md`). Decide when and how the Flutter client adopts refresh tokens, categories, places, and submission endpoints; those remain local for now.
4. Ads: does the legacy ads video feature carry over?
5. Offline maps required?
6. Localization languages.
7. Minimum OS versions: current targets are Android 7.0 (API 24) and iOS 15.0 (§3); confirm they stay for release.
8. Analytics/crash reporting (e.g. Crashlytics), and its privacy impact.

---

## 14. Code Examples: Control Flow & Structure

Examples are illustrative. Obey §0 first: match the existing human code (§0.7, Rule 2), and do not touch existing files to "apply" these examples.
Examples assume Dart 3+. Names like `Place` and `SearchFailure` are placeholders.

### 14.1 Control Flow

#### A. Guard clauses, not deep nesting

❌ Bad: pyramid of nested `if`/`else`; the happy path is buried.

```dart
Future<void> startTracking() async {
  if (await Geolocator.isLocationServiceEnabled()) {
    final permission = await Geolocator.checkPermission();
    if (permission != LocationPermission.denied) {
      if (permission != LocationPermission.deniedForever) {
        _listen();
      } else {
        _showError('Enable location in Settings');
      }
    } else {
      _showError('Location permission is required');
    }
  } else {
    _showError('Turn on location services');
  }
}
```

✅ Good: handle failures first and exit early; the happy path reads straight down.

```dart
Future<void> startTracking() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    _showError('Turn on location services');
    return;
  }

  final permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.deniedForever) {
    _showError('Enable location in Settings');
    return;
  }
  if (permission == LocationPermission.denied) {
    _showError('Location permission is required');
    return;
  }

  _listen();
}
```

#### B. Exhaustive `switch` on enums, not `if/else` on strings

❌ Bad: stringly-typed; a typo or a new state compiles silently.

```dart
String statusMessage(String status) {
  if (status == 'granted') {
    return 'Location on';
  } else if (status == 'denied') {
    return 'Allow location to see your position';
  } else if (status == 'deniedForever') {
    return 'Enable location in Settings';
  }
  return '';
}
```

✅ Good: the compiler forces every case to be handled.

```dart
enum LocationStatus { granted, denied, deniedForever, serviceOff }

String statusMessage(LocationStatus status) => switch (status) {
      LocationStatus.granted => 'Location on',
      LocationStatus.denied => 'Allow location to see your position',
      LocationStatus.deniedForever => 'Enable location in Settings',
      LocationStatus.serviceOff => 'Turn on location services',
    };
```

#### C. Error handling: never swallow, always handle the failure path

❌ Bad: empty `catch`, no UI feedback, uses `context`/`setState` after `await` without checking `mounted`.

```dart
Future<void> _search(String query) async {
  try {
    final places = await _repo.search(query);
    setState(() => _results = places);
  } catch (_) {}
}
```

✅ Good: catch the specific failure, show it, check `mounted` after every `await`.

```dart
Future<void> _search(String query) async {
  try {
    final places = await _repo.search(query);
    if (!mounted) return;
    setState(() {
      _results = places;
      _error = null;
    });
  } on SearchFailure catch (e) {
    if (!mounted) return;
    setState(() => _error = e.message);
  }
}
```

#### D. Debounce user input (Mapbox bills per request)

❌ Bad: one API request per keystroke.

```dart
TextField(onChanged: _search)
```

✅ Good: debounce, and cancel the timer in `dispose`.

```dart
Timer? _debounce;

void _onQueryChanged(String query) {
  _debounce?.cancel();
  _debounce = Timer(const Duration(milliseconds: 300), () => _search(query));
}

@override
void dispose() {
  _debounce?.cancel();
  super.dispose();
}
```

#### E. Null safety: no `!` on values that can change

❌ Bad: the bang operator crashes if the value becomes null between check and use.

```dart
if (_position != null) {
  _moveCamera(_position!.latitude, _position!.longitude);
}
```

✅ Good: copy to a local so promotion is safe.

```dart
final position = _position;
if (position == null) return;
_moveCamera(position.latitude, position.longitude);
```

### 14.2 Code Structure

#### A. Keep layers separate: no HTTP, tokens, or URLs in widgets

❌ Bad: widget calls the network directly, hardcodes URL and token, mixes parsing with UI.

```dart
class _HomeScreenState extends State<HomeScreen> {
  Future<void> _search(String q) async {
    final res = await http.get(Uri.parse(
        'https://api.mapbox.com/<endpoint>/$q.json?access_token=pk.HARDCODED'));
    final data = jsonDecode(res.body);
    setState(() => _results = data['features']);
  }
  // 400 more lines of build() ...
}
```

✅ Good: the widget only talks to a repository; the token comes from build-time config (§5).

```dart
// core/config/env.dart
const mapboxToken = String.fromEnvironment('MAPBOX_ACCESS_TOKEN');

// data/repositories/place_search_repository.dart
class PlaceSearchRepository {
  PlaceSearchRepository(this._client);
  final http.Client _client;

  Future<List<Place>> search(String query) async {
    final uri = Uri.https('api.mapbox.com', '<endpoint>/$query.json', {
      'access_token': mapboxToken,
    });
    final res = await _client.get(uri);
    if (res.statusCode != 200) throw const SearchFailure('Search failed');
    return Place.listFromJson(jsonDecode(res.body));
  }
}

// features/home/presentation/screens/home_screen.dart
// Widget calls _repo.search(query); no http, no JSON, no token here.
```

#### B. Small widgets, not one giant `build()`

❌ Bad: one 300-line `build()` with nested widgets and inline logic.

```dart
Widget build(BuildContext context) {
  return Scaffold(
    body: Stack(children: [
      MapWidget(/* ... */),
      Positioned(top: 40, left: 16, right: 16, child: Container(/* 60 lines: search bar */)),
      Positioned(bottom: 24, right: 16, child: Container(/* 40 lines: recenter button */)),
      // ...
    ]),
  );
}
```

✅ Good: extract by responsibility into widget classes (not helper methods that return widgets).

```dart
Widget build(BuildContext context) {
  return Scaffold(
    body: Stack(
      children: [
        MapWidget(/* ... */),
        const Positioned(top: 40, left: 16, right: 16, child: SearchBar()),
        Positioned(bottom: 24, right: 16, child: RecenterButton(onPressed: _recenter)),
      ],
    ),
  );
}
```

#### C. No over-engineering (§0.7, Rule 1)

❌ Bad: interface + implementation + factory for a single boolean setting.

```dart
abstract class SettingsStorage {
  bool get useMetric;
  Future<void> setUseMetric(bool value);
}

class SharedPrefsSettingsStorage implements SettingsStorage { /* ... */ }

class SettingsStorageFactory {
  static SettingsStorage create() => SharedPrefsSettingsStorage(/* ... */);
}
```

✅ Good: one small class. Add an interface later, when a second implementation exists.

```dart
class SettingsStore {
  SettingsStore(this._prefs);
  final SharedPreferences _prefs;

  bool get useMetric => _prefs.getBool('useMetric') ?? true;
  Future<void> setUseMetric(bool value) => _prefs.setBool('useMetric', value);
}
```

#### D. No magic values

❌ Bad: unexplained literals scattered through the code.

```dart
if (distanceMeters < 50) _showArrivedBanner();
Timer(const Duration(milliseconds: 300), _search);
```

✅ Good: name the value once, where it is used, only when it has meaning.

```dart
const arrivalThresholdMeters = 50;
if (distanceMeters < arrivalThresholdMeters) _showArrivedBanner();
```

#### E. Comments: why, not what (§0.7, Rule 3)

❌ Bad: comments restate the code.

```dart
// Increment the counter by one
count++;

// Check if position is null
if (position == null) return;

// ===== Search Section =====
```

✅ Good: one comment, and only for what the code cannot say.

```dart
// Debounce: Mapbox bills per search request.
_debounce = Timer(const Duration(milliseconds: 300), () => _search(query));
```

### 14.3 Working Around Human Code (§0.2, §0.4, §0.5)

Task: "Add a recenter button to the map screen."

❌ Bad: agent opens existing `home_screen.dart`, rewrites `build()`, renames variables, reformats the file.

✅ Good: agent creates a **new** file, then **proposes** the one-line wiring and waits.

```dart
// NEW FILE: features/home/presentation/widgets/recenter_button.dart
class RecenterButton extends StatelessWidget {
  const RecenterButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.small(
      onPressed: onPressed,
      child: const Icon(Icons.my_location),
    );
  }
}
```

Agent reply to the human:

```
I did not edit home_screen.dart. To wire it in, add this inside the Stack
children (around line 84) and an import for recenter_button.dart:

  Positioned(bottom: 24, right: 16, child: RecenterButton(onPressed: _recenter)),

_recenter() does not exist yet. Want me to propose it, or will you write it?
```

### 14.4 Consistency Check (§0.7, Rule 2)

If neighboring human code uses `StatefulWidget` + `ChangeNotifier`:

- ❌ Bad: introduce Riverpod, BLoC, or `freezed` for one new screen.
- ✅ Good: use `StatefulWidget` + `ChangeNotifier` with the same naming and file layout, and mention in your reply that the codebase and §2 differ so the maintainer can decide.