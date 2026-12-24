[← Docs index](README.md)

# Project Overview

Bully Map is a geolocation/navigation app built with **Flutter** for **iOS and Android**. It is a ground-up rebuild of a previous native Kotlin (Android-only) app. **Do not port or copy code from the legacy Kotlin project**; use it only as a rough feature reference.

The product differentiator is the voice guidance: pre-recorded clips that bully the user, bundled in English (David, Yas) and Cebuano (Jam) packs. Map rendering, search, and routing use Mapbox; turn-by-turn guidance, rerouting, and voice playback are custom app code.

Server-side features (accounts, categories, places, place submissions) are provided by the **ASP.NET Core Web API** in `../../backend/`; the Flutter client keeps its data on device until backend integration lands. See [TECH_STACK.md](TECH_STACK.md) for the backend API rules and [`../../backend/AGENTS.md`](../../backend/AGENTS.md) for the backend agent instructions.

**Screens and features in the codebase today:**

| Feature | What it does |
|---|---|
| Intro (`features/intro`) | Entry route after the Mapbox token check. Placeholder content today; leads to Home. |
| Home (`features/home`) | Full-screen Mapbox map: live location, recenter/compass, style picker, text and voice search, category chips, pin details, and an "advertise location" form saved to the local database. |
| Navigation (`features/home`) | In-app driving mode on the Home map: Directions API route, route line, HUD with ETA, step tracking, off-route reroute, and voice prompts. Picture-in-picture HUD on Android. |
| Profile (`features/profile`) | Local profile card and edit form (name, contact, address), stored on device. Loading, empty, and error states. |
| Settings (`features/settings`) | Appearance (System/Light/Dark), voice language and character, About, and Feedback. Tagalog is listed but has no recorded lines yet. |
| Error (`features/error`) | Missing-Mapbox-token screen and not-found screen. |

**Maintainers:** Charles Henry M. Tinoy Jr. (lead), Zechariah Etcuban.
**Client owns:** Mapbox account, Apple Developer account, Google Play Console account **[TBD: confirm]**.
