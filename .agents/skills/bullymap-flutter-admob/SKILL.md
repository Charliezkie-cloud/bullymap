---
name: bullymap-flutter-admob
description: Plan, implement, review, or troubleshoot Google AdMob with the Google Mobile Ads Flutter plugin on Android and iOS, including banner, interstitial, rewarded, rewarded interstitial, native, and app open ads, consent, testing, and release checks.
---

# Google AdMob for Flutter on Android and iOS

Use this skill for any AI coding assistant working on Google AdMob / Google Mobile Ads in a Flutter app, especially this Bully Map repository. Cover all six Google Mobile Ads Flutter formats: banner, interstitial, rewarded, rewarded interstitial, native, and app open. Help the maintainer decide which formats fit the requested experience; do not add every format just because this skill covers them.

## Source of truth

Start with Google's [Flutter plugin quick start](https://developers.google.com/admob/flutter/quick-start). Before implementation, check the current official documentation and the installed `google_mobile_ads` package version. Plugin APIs, minimum platform versions, manifest requirements, and policy guidance change. Do not rely on remembered version numbers or copy examples from old articles. Follow the current format guides linked below and check the package API for the installed version.

## Bully Map repository rules

Read the repository's `AGENTS.md` before proposing or changing code. Its protected-human-code rule applies to this skill:

- Treat all existing files and lines as human-owned. Do not modify them unless the user explicitly authorizes the exact file or function. This includes Dart, tests, `pubspec.yaml` / `pubspec.lock`, Gradle files, `AndroidManifest.xml`, `Info.plist`, and native iOS/Android code.
- For setup that requires a protected file, give the exact proposed diff and why it is needed; wait for authorization before applying it. Prefer additive adapters and new files where they fit, but do not bypass required registration or platform setup.
- Do not add dependencies without the user's authorization to change `pubspec.yaml`. If `google_mobile_ads` or a required consent package is missing, explain the need and propose the exact dependency change.
- Do not reformat unrelated files, add mediation networks, or change project configuration as incidental cleanup.
- Match this repository's existing static controller and `ValueNotifier` style, `material_ui` import convention, and feature-first layout. Do not introduce Riverpod, BLoC, or a new state-management package.
- Bully Map navigation is safety-sensitive. Never show ads over active turn-by-turn navigation, route decisions, location permission prompts, voice guidance, or other time-sensitive map interactions. Do not interrupt or obscure map attribution. Prefer placements outside navigation and other critical flows.

## Workflow

1. **Clarify product scope when needed.** Identify intended placements, user benefit, whether rewards exist, target markets and age groups, and whether the user wants implementation or a plan/review. Ask about unresolved privacy or reward behavior rather than inventing it.
2. **Inspect the current project.** Read the relevant `AGENTS.md`, `pubspec.yaml`, app startup, router/shell, theme and relevant screen/controller files, and native config read-only. Confirm Flutter, Dart, Android, iOS and plugin versions. Check whether consent management or ads code already exists before suggesting additions.
3. **Check official requirements.** Review the quick start and relevant format/privacy/test guides. Treat Google's current documentation and app-specific store/policy requirements as authoritative. If a requirement is unclear or market-specific, flag it for the maintainer rather than guessing.
4. **Map each requirement to permitted files.** Separate new-file work from edits to protected files. State any required package/native/config change with an exact proposed diff before making it. Never use real ad traffic during development.
5. **Implement the smallest complete flow.** Initialize once, gate ad requests on consent when applicable, load the chosen format at an appropriate time, provide a usable no-fill/failure path, handle callbacks, and dispose ad objects at the right lifecycle boundary.
6. **Verify and report.** Run only checks allowed by the repository instructions and scope them to authorized changes. Do not claim device or release verification unless actually performed on Android and iOS. Report platform-specific work that still needs a human/device check.

## Standard setup

- Use the Google Mobile Ads Flutter plugin (`google_mobile_ads`) and its current setup guide. Confirm the official minimum Flutter/toolchain requirements against this repository before proposing an integration.
- Distinguish the **AdMob app ID** from an **ad unit ID**. App IDs are configured once per platform; each placement uses its own ad unit ID. Never substitute one for the other.
- The official setup uses the Android app ID in `android/app/src/main/AndroidManifest.xml` as `com.google.android.gms.ads.APPLICATION_ID`, and the iOS app ID in `ios/Runner/Info.plist` as `GADApplicationIdentifier`. Use the app's actual registered IDs only for authorized production configuration. Google's sample app IDs are for development examples, not production.
- For Android, also configure Google's [GMA Next-Gen SDK](https://developers.google.com/admob/flutter/android-next) when supported by the installed Google Mobile Ads Flutter plugin. The current guide requires plugin 9.0.0 or later, Android Gradle API-level configuration, and `USE_NEXT_GEN_SDK=true` on every Android build/run (or the IDE launch configuration). Confirm current minimum/compile API levels in the guide; do not guess or silently raise project versions.
- Treat Next-Gen setup as Android-specific; keep the standard Google Mobile Ads Flutter setup for iOS. If mediation is present, follow Google's current migration guidance for excluding duplicate `com.google.android.gms` modules. If native ad templates are used, apply Google's Android Next-Gen `NativeAdFactory` import and `NativeAdView` layout updates. Do not assume legacy native templates/configuration work unchanged.
- The Next-Gen setup changes Gradle files and build/run configuration, which are protected in this repository. For a real implementation, inspect the installed plugin and existing Android configuration, then provide the exact required diffs and wait for explicit authorization before editing. If supporting both legacy and Next-Gen Android SDKs is a stated requirement, use Google's conditional-dependency approach and document the build declaration for each mode.
- Initialize with `MobileAds.instance.initialize()` early and only once, following the current startup flow. Do not request ads before initialization and any applicable consent gate. Avoid blocking app startup on ad load; ad failure must not prevent core app use.
- Keep platform-specific configuration paired and consistent. For iOS, check the current Xcode, CocoaPods, deployment-target, and privacy manifest requirements; for Android, check the current Gradle, Android SDK, manifest, and minimum API requirements. Do not infer requirements from an old plugin version.
- Keep IDs in one clearly named configuration location consistent with project conventions; select the Android or iOS unit ID by runtime platform. Do not scatter IDs through widgets, commit credentials, or include live production unit IDs in tests/examples. Ad IDs are identifiers, not a substitute for secrets management.
- Never add permissions or tracking behavior speculatively. Explain any platform declarations, consent implications, or store disclosures required by the current integration.

## Format guidance

Use the official [format overview](https://developers.google.com/admob/flutter/quick-start) to select the relevant guide. Every ad object must have lifecycle and failure handling appropriate to the installed plugin version.

| Format | Placement and implementation standards |
|---|---|
| Banner | Use an adaptive size appropriate to its container and orientation. Reserve measured space, include safe-area/layout handling, and avoid placing it next to controls where accidental taps are likely. Use anchored adaptive for a fixed position and inline adaptive for scrollable content when suitable. Load only while the placement is relevant and dispose when removed. [Guide](https://developers.google.com/admob/flutter/banner) |
| Interstitial | Show only at a natural break the user expects, never on app launch, every navigation action, or in the middle of a task. Preload near a likely transition, show only when ready, then dispose and reload for a later opportunity. Provide a no-ad continuation. [Guide](https://developers.google.com/admob/flutter/interstitial) |
| Rewarded | Make the offer voluntary and state the reward and conditions clearly before the user opts in. Grant the reward only in the SDK's earned-reward callback; handle dismissal without reward, load/show failure, and already-granted cases without duplicating the reward. [Guide](https://developers.google.com/admob/flutter/rewarded) |
| Rewarded interstitial | It is not opt-in in the same way as rewarded ads. Before showing, present the required intro with clear reward messaging and a skip option. Grant reward only from the earned-reward callback; never block continuing when the ad is unavailable. [Guide](https://developers.google.com/admob/flutter/rewarded-interstitial) |
| Native | Use native templates if their supported styling is enough. Custom platform layouts require Android and iOS native implementation and registration plus Dart wiring; these are protected files in this repository, so propose the exact native diffs and obtain authorization first. Preserve required ad attribution/disclosure and asset requirements. [Guide](https://developers.google.com/admob/flutter/native) |
| App open | Use only for a genuine loading/foreground transition. Avoid the first app launch and do not show after the user has reached usable content. Track app lifecycle, prevent overlapping displays, check expiration using the current documented limit, and reload after dismissal/failure. [Guide](https://developers.google.com/admob/flutter/app-open) |

## Privacy and consent

- Determine whether users, regions, audience age, and the app's data practices require consent, privacy choices, or other disclosures. Do not make legal conclusions; link the relevant official guidance and flag jurisdiction-specific questions for the maintainer.
- Review Google's [UMP Flutter setup](https://developers.google.com/admob/flutter/privacy) when consent management is needed. Follow the current flow to refresh consent information at launch, show any required form, expose a privacy-options entry point when required, and check `canRequestAds()` before requesting ads. Prevent duplicate ad requests during consent callbacks.
- Do not assume a prior cached choice is sufficient, that every geography follows the same flow, or that adding UMP alone completes privacy compliance. Align implementation with the configured AdMob privacy messages and the app's store disclosures.
- If personalized advertising, child-directed treatment, age-restricted audiences, ATT, or other platform/privacy flags are in scope, check current Google and Apple/Google Play requirements before coding. Do not infer an audience classification.

## Testing and release

- Use Google's dedicated test ad unit IDs or registered test devices on both platforms. Google supplies different test unit IDs by platform and format. Never click live ads during development; never put production ad unit IDs in automated tests.
- Test success, no-fill/load failure, show failure, dismissal, offline use, repeated screen visits, app pause/resume, orientation/size changes where applicable, and safe-area/layout behavior. Verify rewards are issued once and only when earned.
- Exercise UMP test geography and privacy-options flows when consent is part of scope. Keep debug geography and test-device configuration out of production behavior.
- Before release, replace test units with the correct platform's production unit IDs, verify both app IDs, remove temporary test/debug settings, review current Google Play and App Store privacy/ad disclosures, and build/install on real Android and iOS devices. Confirm app core behavior still works if ads fail or are unavailable.
- Do not promise revenue, fill rates, or policy approval. Ad serving may depend on account approval, app review, geography, inventory, and configuration outside the codebase.

## Official documentation index

- [Flutter plugin quick start](https://developers.google.com/admob/flutter/quick-start)
- [GMA Next-Gen SDK for Android](https://developers.google.com/admob/flutter/android-next)
- [Banner ads](https://developers.google.com/admob/flutter/banner)
- [Interstitial ads](https://developers.google.com/admob/flutter/interstitial)
- [Rewarded ads](https://developers.google.com/admob/flutter/rewarded)
- [Rewarded interstitial ads](https://developers.google.com/admob/flutter/rewarded-interstitial)
- [Native ads](https://developers.google.com/admob/flutter/native)
- [App open ads](https://developers.google.com/admob/flutter/app-open)
- [UMP privacy and consent](https://developers.google.com/admob/flutter/privacy)
- [Test ads](https://developers.google.com/admob/flutter/test-ads)

