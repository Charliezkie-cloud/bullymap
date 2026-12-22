[← Docs index](README.md)

# Commands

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
