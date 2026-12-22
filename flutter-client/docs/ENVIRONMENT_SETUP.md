[← Docs index](README.md)

# Environment Setup

This project does not use FVM and has no `.fvmrc`. Use **Flutter 3.47.9 stable (Dart 3.13.7)**, the toolchain recorded in `README.md`; `pubspec.lock` enforces Dart `>=3.13.7` and Flutter `>=3.47.0`.

```bash
flutter --version                         # confirm the toolchain
flutter pub get
flutter doctor -v
flutter run --dart-define-from-file=.env  # token, see SECRETS_AND_CONFIGURATION.md
```

Platform requirements:

- **Android:** JDK 17, Android SDK, device or emulator with Google Play services. `compileSdk = 37`; `minSdk` uses the Flutter default (README lists Android 7.0 / API 24). Check the current `mapbox_maps_flutter` requirement before changing either. Picture-in-picture needs `android:supportsPictureInPicture="true"` (already in the manifest).
- **iOS:** macOS + Xcode, CocoaPods for the plugin pods, deployment target 15.0. `Info.plist` already declares `NSLocationWhenInUseUsageDescription` and `NSMicrophoneUsageDescription` (used by voice search). Use a real device for reliable location testing.
- Never commit `build/`, `Pods/`, `.gradle/`, `.idea/`, `.dart_tool/`, or `.env`.
