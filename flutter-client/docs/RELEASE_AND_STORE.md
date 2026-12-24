[← Docs index](README.md)

# Release & Store Notes

- **Android:** signed App Bundle (`.aab`); upload keystore stored outside the repo, backed up securely, owned by the client's organization or documented handover **[TBD]**.
- **iOS:** needs Apple Developer account, bundle ID, signing/provisioning, App Privacy ("nutrition label") answers, and a justified location-usage string.
- **Privacy:** publish a privacy policy covering location data before store submission. Collect the minimum; no location leaves the device unless a feature requires it. The ASP.NET Core Web API in `../../backend/` stores accounts, places, and place submissions server-side, so update the policy for those flows before shipping client integration. Analytics remain **[TBD]**.
- Account ownership (Mapbox, Play Console, App Store Connect) must stay with the **client**, not individual developers.
