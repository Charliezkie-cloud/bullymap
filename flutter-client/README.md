# Bully Map

Navigation app for iOS and Android where the voice guidance bullies you in English, Tagalog, and Cebuano.

## Table of Contents

- [About](#about)
- [Features](#features)
- [Voice Languages](#voice-languages)
- [Supported Platforms](#supported-platforms)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Configuration](#configuration)
- [Content Notice](#content-notice)
- [Project Status](#project-status)
- [License](#license)
- [Contact](#contact)

## About

Bully Map is a mobile navigation app built with Flutter and the Mapbox SDK. It runs on iOS and Android from a single codebase.

Normal navigation apps give polite, neutral directions. Bully Map does not. The voice guidance bullies the user while guiding them to their destination. Users can choose to be bullied in English, Tagalog, or Cebuano.

The map and routing are powered by Mapbox. The voices are custom and are the main feature of the app.

This project is client work. The source code is closed.

## Features

- Map navigation powered by the Mapbox SDK
- Custom navigation voices that bully the user while giving directions
- Voice guidance in three languages: English, Tagalog, and Cebuano
- Sign-up, sign-in, and profile sync with the Bully Map backend
- Single Flutter codebase for iOS and Android

## Voice Languages

| Language | Bully Voice |
|---|---|
| English | Yes |
| Tagalog | Yes |
| Cebuano | Yes |

## Supported Platforms

| Platform | Supported |
|---|---|
| Android | Yes |
| iOS | Yes |

Minimum versions: Android 7.0 (API level 24) and iOS 15.0.

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter |
| Language | Dart |
| Maps and Navigation | Mapbox SDK |
| Target Platforms | iOS, Android |

Voices are pre-recorded audio clips bundled with the app, not text-to-speech. Other libraries: go_router, geolocator, permission_handler, drift (local SQLite), shared_preferences, dio for the Bully Map API, and flutter_secure_storage for the signed-in session. The backend is the ASP.NET Core Web API in `../backend/`; sign-up, sign-in, and profile updates use it, while the remaining app data stays on the device.

## Project Structure

```
lib/
  app/          App shell, router, and route names
  core/         Config, theme, constants, services, and helpers
  data/         Local SQLite database, models, and repositories
  features/     home/, intro/, profile/, settings/, and error/
  widgets/      Widgets shared by more than one screen
assets/
  audio/        Recorded voice lines
  images/       Map and UI images
android/        Android project
ios/            iOS project
test/           Unit and widget tests
docs/           Setup, commands, and performance notes
pubspec.yaml
```

## Getting Started

Access to this repository is restricted to the client and authorized developers.

### Prerequisites

- Flutter SDK 3.47.9 (stable channel, Dart 3.13.7)
- Android Studio with the Android SDK, for Android builds
- Xcode, for iOS builds (macOS only)
- A Mapbox account with a valid access token

### Setup

1. Clone the repository.
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Add your Mapbox tokens (see [Configuration](#configuration)).
4. Run the app with the local token file:
   ```bash
   flutter run --dart-define-from-file=.env
   ```

## Configuration

The app needs a Mapbox access token to load maps and run navigation, and an HTTPS API address for account access. Do not commit tokens or local addresses to the repository.

Create a `.env` file in the project root containing `MAPBOX_ACCESS_TOKEN=pk.your_token_here` and `API_BASE_URL=https://your-api-host`, then pass it at run and build time with `--dart-define-from-file=.env`. The file is gitignored; never commit it. Use only the public `pk.` token in the app.

Sign-up and sign-in use the backend account endpoints. Sign-up collects credentials and profile details in two screens. Profiles can still be edited locally when nobody is signed in; creating the first profile from the empty Profile state starts sign-up.

## Content Notice

The navigation voices are intentionally rude and are meant as humor. The app is not meant to insult or harm anyone for real. Content rating: the voices contain occasional mild profanity, so expect a Teen (12+) rating; confirm the final rating through the App Store and Google Play questionnaires.

## Project Status

Status: In development.

## License

Proprietary. This is client work and the source code is closed. All rights reserved. Copying, distribution, or use without written permission from the owner is not allowed.
