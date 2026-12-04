---
name: bullymap-flutter-settings-screen
description: Build or modify the Settings screen in this Flutter app (iOS + Android) to match the project's reference layout: large title, grouped rounded cards, Appearance theme picker (System/Light/Dark), Capture toggles/rows, App settings rows, floating bottom nav clearance. Uses Riverpod + shared_preferences. Use when asked to create, extend, restyle, or fix the settings screen or add a new setting row/section.
---

# Flutter Settings Screen

Generate the Settings screen from the reference UI using small reusable widgets, Riverpod state, and persisted settings. Same layout on both platforms; only platform-native behaviors adapt.

## 0. Before writing code (ask if unknown)

1. Flutter/Dart version (`flutter --version`) and whether `flutter_riverpod`, `shared_preferences` are already in `pubspec.yaml`.
2. Is there an existing `ThemeData`/design tokens file? Reuse it; do not create a second theme source.
3. Does a floating bottom nav exist? Get its height (reference: ~64 + safe-area).
4. Which settings are real now vs. placeholders (Language, Data, Notifications, etc.).

Do not invent settings. Unknown rows render as `SettingsTile` with an `onTap: null` TODO, not fake logic.

## 1. Reference layout spec

```
Scaffold (bg: surface)
└─ ListView (padding: 20 horiz, top safe area + 24, bottom: navHeight + safeBottom + 24)
   ├─ Title "Settings"                 34sp, w600
   ├─ SectionHeader "Appearance"       22sp, w600, 32 top gap, 12 bottom gap
   ├─ SettingsCard
   │   └─ ThemePicker  [System | Light | Dark]  (3 equal columns, 12 gap)
   ├─ SectionHeader "Capture"
   ├─ SettingsCard
   │   ├─ SwitchTile  icon, "Auto-save"
   │   ├─ ValueTile   icon, "Default open state"  → "Quick"   >
   │   └─ ValueTile   icon, "Voice capture"       → "Default" >
   ├─ SectionHeader "App settings"
   └─ SettingsCard (ValueTile / Tile rows: Notifications, Language, Data, ...)
```

Tokens (put in a `ThemeExtension<SettingsColors>`, never hardcode in widgets):

| Token | Dark | Light |
|---|---|---|
| background | #0B0B0C | #F2F2F7 |
| card | #1C1C1E | #FFFFFF |
| divider | white @ 8% | black @ 8% |
| textPrimary | #FFFFFF | #111111 |
| textSecondary | white @ 50% | black @ 50% |
| accent | #5B3DF5 | #5B3DF5 |

Metrics: card radius 20, row min height 56, row horizontal padding 16, leading icon 24 with 16 gap, divider inset starts at the label (not under the icon), chevron 16, theme preview tile ~96x110 with radius 16, selected = 2px accent border + 24px accent circle check badge at bottom-left, label centered under tile.

## 2. Structure

```
lib/features/settings/
├─ domain/app_settings.dart
├─ data/settings_repository.dart
├─ application/settings_controller.dart     (Riverpod Notifier)
└─ presentation/
   ├─ settings_screen.dart
   └─ widgets/
      ├─ settings_card.dart
      ├─ settings_section_header.dart
      ├─ settings_tile.dart                 (Tile, ValueTile, SwitchTile)
      └─ theme_mode_picker.dart
```

Rules: UI never touches `SharedPreferences`; only the repository does. Screen reads state via `ref.watch(settingsControllerProvider.select(...))` so toggling one setting does not rebuild everything.

## 3. Domain + persistence

```dart
// domain/app_settings.dart
enum OpenState { quick, full }
enum VoiceCapture { off, defaultMode }

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.autoSave = true,
    this.openState = OpenState.quick,
    this.voiceCapture = VoiceCapture.defaultMode,
  });

  final ThemeMode themeMode;
  final bool autoSave;
  final OpenState openState;
  final VoiceCapture voiceCapture;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? autoSave,
    OpenState? openState,
    VoiceCapture? voiceCapture,
  }) => AppSettings(
        themeMode: themeMode ?? this.themeMode,
        autoSave: autoSave ?? this.autoSave,
        openState: openState ?? this.openState,
        voiceCapture: voiceCapture ?? this.voiceCapture,
      );
}
```

```dart
// data/settings_repository.dart
class SettingsRepository {
  SettingsRepository(this._prefs);
  final SharedPreferences _prefs;

  static const _kTheme = 'settings.themeMode';
  static const _kAutoSave = 'settings.autoSave';
  static const _kOpenState = 'settings.openState';
  static const _kVoice = 'settings.voiceCapture';

  AppSettings load() => AppSettings(
        themeMode: _enum(ThemeMode.values, _prefs.getString(_kTheme), ThemeMode.system),
        autoSave: _prefs.getBool(_kAutoSave) ?? true,
        openState: _enum(OpenState.values, _prefs.getString(_kOpenState), OpenState.quick),
        voiceCapture: _enum(VoiceCapture.values, _prefs.getString(_kVoice), VoiceCapture.defaultMode),
      );

  Future<void> save(AppSettings s) async {
    await _prefs.setString(_kTheme, s.themeMode.name);
    await _prefs.setBool(_kAutoSave, s.autoSave);
    await _prefs.setString(_kOpenState, s.openState.name);
    await _prefs.setString(_kVoice, s.voiceCapture.name);
  }

  // Store enums by name with a safe fallback so renaming/removing a value never crashes.
  T _enum<T extends Enum>(List<T> values, String? name, T fallback) =>
      values.asNameMap()[name] ?? fallback;
}
```

## 4. Riverpod controller

```dart
// application/settings_controller.dart
final sharedPrefsProvider = Provider<SharedPreferences>(
  (_) => throw UnimplementedError('Override in main()'),
);

final settingsRepositoryProvider =
    Provider((ref) => SettingsRepository(ref.watch(sharedPrefsProvider)));

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(settingsRepositoryProvider).load();

  Future<void> _update(AppSettings next) async {
    state = next; // optimistic, UI responds instantly
    await ref.read(settingsRepositoryProvider).save(next);
  }

  void setThemeMode(ThemeMode m) => _update(state.copyWith(themeMode: m));
  void setAutoSave(bool v) => _update(state.copyWith(autoSave: v));
  void setOpenState(OpenState v) => _update(state.copyWith(openState: v));
  void setVoiceCapture(VoiceCapture v) => _update(state.copyWith(voiceCapture: v));
}
```

`main.dart`: load prefs BEFORE `runApp` to avoid a wrong-theme flash on cold start.

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(
    overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
    child: const App(),
  ));
}

// App build():
final mode = ref.watch(settingsControllerProvider.select((s) => s.themeMode));
return MaterialApp(theme: lightTheme, darkTheme: darkTheme, themeMode: mode, ...);
```

## 5. Reusable widgets

```dart
class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<SettingsColors>()!;
    return Container(
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias, // ripple/press states respect the radius
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(height: 1, thickness: 1, indent: 56, color: c.divider),
          ],
        ],
      ),
    );
  }
}
```

```dart
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key, required this.icon, required this.title,
    this.value, this.trailing, this.onTap,
  });
  final IconData icon;
  final String title;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<SettingsColors>()!;
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Icon(icon, size: 24, color: c.textPrimary),
            const SizedBox(width: 16),
            Expanded(child: Text(title, style: TextStyle(fontSize: 17, color: c.textPrimary))),
            if (value != null)
              Text(value!, style: TextStyle(fontSize: 16, color: c.textSecondary)),
            if (trailing != null) trailing!
            else if (onTap != null) ...[
              const SizedBox(width: 8),
              Icon(isIOS ? CupertinoIcons.chevron_forward : Icons.chevron_right,
                   size: 16, color: c.textSecondary),
            ],
          ]),
        ),
      ),
    );
  }
}

class SettingsSwitchTile extends StatelessWidget {
  const SettingsSwitchTile({super.key, required this.icon, required this.title,
      required this.value, required this.onChanged});
  final IconData icon; final String title; final bool value; final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SettingsTile(
        icon: icon, title: title,
        onTap: () => onChanged(!value), // whole row toggles, not just the switch
        trailing: Switch.adaptive(value: value, onChanged: onChanged),
      );
}
```

Style the switch through `SwitchThemeData` (accent track) instead of `activeColor` parameters, because those parameter names changed across Flutter versions. Check against the installed version.

Theme picker (three previews, selected state):

```dart
class ThemeModePicker extends StatelessWidget {
  const ThemeModePicker({super.key, required this.value, required this.onChanged});
  final ThemeMode value; final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          for (final m in [ThemeMode.system, ThemeMode.light, ThemeMode.dark]) ...[
            Expanded(child: _ThemeOption(mode: m, selected: m == value, onTap: () => onChanged(m))),
            if (m != ThemeMode.dark) const SizedBox(width: 12),
          ],
        ]),
      );
}
// _ThemeOption: AspectRatio(0.88) preview + 2px accent border when selected,
// check badge (Positioned bottom-left), label below. System preview = left half light
// miniature, right half dark (ClipRect + Align widthFactor 0.5 twice, or a Row of two Expanded).
// Wrap in Semantics(button: true, selected: selected, label: '<Mode> theme').
```

## 6. Screen

```dart
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  static const navHeight = 64.0; // keep in sync with the floating nav

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsControllerProvider);
    final ctrl = ref.read(settingsControllerProvider.notifier);
    final mq = MediaQuery.of(context);

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, mq.padding.top + 24, 20, navHeight + mq.padding.bottom + 24),
        children: [
          Text('Settings', style: Theme.of(context).textTheme.displaySmall),
          const SettingsSectionHeader('Appearance'),
          SettingsCard(children: [
            ThemeModePicker(value: s.themeMode, onChanged: ctrl.setThemeMode),
          ]),
          const SettingsSectionHeader('Capture'),
          SettingsCard(children: [
            SettingsSwitchTile(icon: Icons.cloud_done_outlined, title: 'Auto-save',
                value: s.autoSave, onChanged: ctrl.setAutoSave),
            SettingsTile(icon: Icons.open_in_full, title: 'Default open state',
                value: s.openState == OpenState.quick ? 'Quick' : 'Full',
                onTap: () => _pickOpenState(context, ctrl, s.openState)),
            SettingsTile(icon: Icons.graphic_eq, title: 'Voice capture', value: 'Default',
                onTap: () {/* TODO */}),
          ]),
          const SettingsSectionHeader('App settings'),
          // SettingsCard(children: [...]),
        ],
      ),
    );
  }
}
```

## 7. Platform adaptation (layout stays identical)

- Switch: `Switch.adaptive`.
- Chevron icon: Cupertino on iOS, Material on Android (already in `SettingsTile`).
- Pickers (Default open state, Voice capture): iOS → `showCupertinoModalPopup` + `CupertinoActionSheet`; Android → `showModalBottomSheet` with radio rows. Write one helper `showSettingsPicker<T>()` that branches on `Theme.of(context).platform`.
- Haptics: `HapticFeedback.selectionClick()` on theme change and switch toggle (iOS especially).
- Scroll physics: leave default (bouncing on iOS, clamping on Android). Do not force one.
- Do not hardcode safe areas: use `MediaQuery.padding`, so notch/Dynamic Island and Android gesture bar both work.

## 8. Pitfalls checklist (verify before finishing)

- [ ] Last row is fully scrollable above the floating nav (bottom padding includes nav height + safe area).
- [ ] No hardcoded colors in widgets; everything via `SettingsColors` / `ColorScheme`.
- [ ] Both light and dark checked; System mode follows device change live.
- [ ] Theme persists after killing the app; no wrong-theme flash on cold start.
- [ ] Tap targets >= 48dp; selected theme option announces "selected" via Semantics.
- [ ] Large text (`textScaler` 1.5x) does not overflow tile titles: title is `Expanded`, value text uses `maxLines: 1` + ellipsis.
- [ ] Unknown stored enum value falls back to default (no crash after app update).
- [ ] Tiles don't rebuild the whole screen: use `select` for large screens.
- [ ] `flutter analyze` clean; run on one iOS simulator and one Android device/emulator.

## 9. Adding a new setting (procedure)

1. Add field + default to `AppSettings` and `copyWith`.
2. Add a key + load/save line in `SettingsRepository`.
3. Add a setter in `SettingsController`.
4. Add a tile in the right `SettingsCard` on the screen.
5. If it is an enum, handle unknown stored values with the fallback helper.