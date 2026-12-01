[← Docs index](README.md)

# Commands

```bash
fvm flutter pub get

# Fast loop: after each edit, scope to the paths you changed
fvm dart analyze <changed paths>          # e.g. lib/features/home/
dart format <changed paths>
fvm flutter test <test file>              # e.g. test/features/home/

# Full gates: before a PR, or when the task spans many folders
fvm flutter analyze                       # must pass with zero issues
dart format --set-exit-if-changed .       # must pass
fvm flutter test                          # unit + widget tests
fvm flutter test integration_test         # on a device/emulator
fvm flutter run --dart-define-from-file=env/dev.json

# Release builds (never commit outputs)
fvm flutter build appbundle --release --dart-define-from-file=env/prod.json
fvm flutter build ipa --release --dart-define-from-file=env/prod.json
```

During the edit loop, analyze and format **only what you changed**: `fvm dart analyze <changed paths>` and `dart format <changed paths>`. Run full `fvm flutter analyze` and `dart format --set-exit-if-changed .` only before a PR or when the task spans many folders; scoped analysis misses breakage in files that import your changed file. Before declaring any task done, run the full gates. If you could not run something (no device, no macOS), **say so explicitly** instead of implying it passed.
