[← Docs index](README.md)

# Secrets & Configuration (CRITICAL)

The previous app stored its Mapbox token in a committed XML file. **Do not repeat that.**

- **Public Mapbox token (`pk.`)** — injected at build time via `--dart-define-from-file`. Not hardcoded in Dart, XML, plist, or Gradle files.
- **Secret Mapbox token (`sk.`)** — never in the repo, never in app code, never in the app bundle. If the build tooling needs it (check current Mapbox docs; recent SDK versions may not), keep it in the developer's local `~/.gradle/gradle.properties` (Android) and `~/.netrc` (iOS) only.
- The token file is `.env` in the project root: `MAPBOX_ACCESS_TOKEN=pk...`. It is **gitignored** (`*.env` in `.gitignore`) and is never committed. Pass it with `--dart-define-from-file=.env` (see [§3](ENVIRONMENT_SETUP.md) and [§6](COMMANDS.md)).
- `Env.mapBoxAccessToken` in `core/config/env.dart` reads `String.fromEnvironment('MAPBOX_ACCESS_TOKEN')`. `main.dart` gives it to `MapboxOptions`; `app/router.dart` gates the routes on a non-empty `pk` value and shows `NoMapboxTokenScreen` otherwise.
- Restrict the public token in the Mapbox dashboard (URL/bundle ID restrictions where supported) and keep scopes minimal.
- If a secret is ever committed: treat it as leaked, rotate it, then clean history. Do not just delete the file.
- Agents: never print, log, or paste token values into chat, commits, or issues.
