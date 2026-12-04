---
name: bullymap-flutter-profile-screen
description: Build or update the Bully Map Flutter profile UI (profile card, empty/loading/error states, Edit Profile form with discard prompt) as pure presentation widgets.
---

# Bully Map — Profile UI

Generates the **presentation layer only** for the Bully Map profile feature. Widgets receive data through constructors and report actions through callbacks. They never touch Riverpod providers, Drift, or go_router directly, so the data layer can be wired in later without rewriting UI.

## Scope

In scope:
- `ProfileScreen`: title, optional back button, and one of 4 visual states (loading, empty, loaded, error)
- Profile header card: initials avatar, name, email, role · location, Edit Profile button
- Empty state with a **"Set up profile"** button
- `EditProfileScreen`: separate route, form for name/email/role/location, **unsaved-changes discard prompt**, saving indicator
- Widget + unit tests for all of the above

Out of scope (do NOT generate):
- Drift tables/DAOs, repositories, Riverpod providers/notifiers, go_router route definitions
- Field validation rules (a separate skill owns these; this UI only exposes validator hooks)
- Avatar/photo upload, language, currencies, appearance, app security, devices, password, logout, delete account, user roles

## Project constraints

- Flutter Material 3, min Android 7.0 (API 24). Requires Flutter >= 3.27 (`PopScope.onPopInvokedWithResult`, `Color.withValues`).
- Theme follows system light/dark mode, which is configured in the Settings screen. **Never hardcode colors.** Use `Theme.of(context).colorScheme` and `textTheme` only. The orange Edit Profile button comes from `colorScheme.primary`.
- No localization: English strings inline.
- Feature folder: `lib/features/profile/`.
- Read `pubspec.yaml` `name:` for the package import prefix in tests.

## File layout

```
lib/features/profile/presentation/
├── models/
│   └── profile_view_data.dart        # UI model + ProfileViewState (sealed)
├── screens/
│   ├── profile_screen.dart
│   └── edit_profile_screen.dart
└── widgets/
    ├── profile_card_shell.dart       # shared rounded card container
    ├── profile_back_button.dart
    ├── profile_initials_avatar.dart
    ├── profile_header_card.dart
    ├── profile_state_views.dart      # skeleton, empty, error
    └── discard_changes_dialog.dart
test/features/profile/presentation/
└── profile_ui_test.dart
```

## Rules

1. **Dumb widgets.** No `ref.watch`, no DB, no `context.go`. Inputs = constructor params, outputs = `VoidCallback` / `Future<void> Function(...)`.
2. **One UI model.** `ProfileViewData` is the only data shape the UI knows. Mapping from the Drift row happens outside this skill.
3. **State is a sealed class** (`ProfileViewState`) rendered with an exhaustive `switch`. Adding a state forces a compile error everywhere it must be handled.
4. Blank strings are treated as absent (`displayX` getters). Optional rows collapse instead of showing empty gaps.
5. Text must survive long values and large font scaling: `maxLines` + `TextOverflow.ellipsis`, no fixed heights around text.
6. Accessibility: tap targets >= 48dp, decorative avatar excluded from semantics, loading state has a semantics label.
7. Edit form local state (controllers, saving flag) lives in the `State`. Dirty check compares normalized current values vs baseline.
8. Navigation inside widgets uses `Navigator.of(context)` only (works under go_router). Route paths are defined by the caller.

## Steps when invoked

1. Check which files above already exist. Update in place rather than duplicating.
2. Generate/update files from the templates below, keeping the public API (class names, constructor params) stable.
3. Generate/update the tests.
4. Run `dart format`, `flutter analyze`, and `flutter test test/features/profile`. Fix all issues.
5. Visually confirm light AND dark mode, plus text scale 1.3.
6. Report the public API and any deviations. Do not wire providers or routes unless explicitly asked.

## Templates

### models/profile_view_data.dart

```dart
import 'package:flutter/widgets.dart';

/// UI-only representation of the local profile.
@immutable
class ProfileViewData {
  const ProfileViewData({
    required this.name,
    this.email,
    this.role,
    this.location,
  });

  final String name;
  final String? email;
  final String? role;
  final String? location;

  String get displayName => name.trim();
  String? get displayEmail => _clean(email);
  String? get displayRole => _clean(role);
  String? get displayLocation => _clean(location);

  static const _suffixes = {'jr', 'sr', 'ii', 'iii', 'iv'};

  /// "Charles Henry M. Tinoy Jr." -> "CT". Empty name -> "?".
  String get initials {
    final words = displayName
        .split(RegExp(r'\s+'))
        .where((w) =>
            w.isNotEmpty &&
            !_suffixes.contains(w.toLowerCase().replaceAll('.', '')))
        .toList();
    if (words.isEmpty) return '?';
    final first = words.first.characters.first;
    final last = words.length > 1 ? words.last.characters.first : '';
    return '$first$last'.toUpperCase();
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  @override
  bool operator ==(Object other) =>
      other is ProfileViewData &&
      other.displayName == displayName &&
      other.displayEmail == displayEmail &&
      other.displayRole == displayRole &&
      other.displayLocation == displayLocation;

  @override
  int get hashCode =>
      Object.hash(displayName, displayEmail, displayRole, displayLocation);
}

/// Visual states of the profile screen.
sealed class ProfileViewState {
  const ProfileViewState();
}

final class ProfileLoading extends ProfileViewState {
  const ProfileLoading();
}

final class ProfileEmpty extends ProfileViewState {
  const ProfileEmpty();
}

final class ProfileLoaded extends ProfileViewState {
  const ProfileLoaded(this.profile);
  final ProfileViewData profile;
}

final class ProfileError extends ProfileViewState {
  const ProfileError(this.message);
  final String message;
}
```

### widgets/profile_card_shell.dart

```dart
import 'package:flutter/material.dart';

class ProfileCardShell extends StatelessWidget {
  const ProfileCardShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
```

### widgets/profile_back_button.dart

```dart
import 'package:flutter/material.dart';

class ProfileBackButton extends StatelessWidget {
  const ProfileBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: () => Navigator.of(context).maybePop(),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      style: IconButton.styleFrom(
        backgroundColor: cs.surfaceContainerLowest,
        foregroundColor: cs.onSurface,
        fixedSize: const Size(44, 44),
      ),
      icon: const Icon(Icons.arrow_back),
    );
  }
}
```

### widgets/profile_initials_avatar.dart

```dart
import 'package:flutter/material.dart';

class ProfileInitialsAvatar extends StatelessWidget {
  const ProfileInitialsAvatar({
    super.key,
    required this.initials,
    this.size = 72,
  });

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    // Decorative: the name below is already announced.
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: cs.primaryContainer,
        ),
        child: Text(
          initials,
          // Fixed-size circle: cap scaling so initials never overflow.
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: 1.3),
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: size * 0.36,
            fontWeight: FontWeight.w700,
            color: cs.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}
```

### widgets/profile_header_card.dart

```dart
import 'package:flutter/material.dart';

import '../models/profile_view_data.dart';
import 'profile_card_shell.dart';
import 'profile_initials_avatar.dart';

class ProfileHeaderCard extends StatelessWidget {
  const ProfileHeaderCard({super.key, required this.profile, this.onEdit});

  final ProfileViewData profile;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final tt = theme.textTheme;
    final email = profile.displayEmail;
    final role = profile.displayRole;
    final location = profile.displayLocation;

    return ProfileCardShell(
      child: Column(
        children: [
          ProfileInitialsAvatar(initials: profile.initials),
          const SizedBox(height: 12),
          Text(
            profile.displayName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (email != null) ...[
            const SizedBox(height: 4),
            Text(
              email,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          if (role != null || location != null) ...[
            const SizedBox(height: 8),
            _ProfileMeta(role: role, location: location),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit Profile'),
            style: FilledButton.styleFrom(
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMeta extends StatelessWidget {
  const _ProfileMeta({this.role, this.location});

  final String? role;
  final String? location;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final role = this.role;
    final location = this.location;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        if (role != null) Text(role, style: style),
        if (role != null && location != null)
          ExcludeSemantics(child: Text('·', style: style)),
        if (location != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on_outlined, size: 14, color: cs.primary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  location,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
```

### widgets/profile_state_views.dart

```dart
import 'package:flutter/material.dart';

import 'profile_card_shell.dart';

class ProfileHeaderSkeleton extends StatelessWidget {
  const ProfileHeaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading profile',
      container: true,
      child: const ExcludeSemantics(
        child: ProfileCardShell(
          child: Column(
            children: [
              _Bone(width: 72, height: 72, radius: 36),
              SizedBox(height: 12),
              _Bone(width: 140, height: 20),
              SizedBox(height: 8),
              _Bone(width: 200, height: 14),
              SizedBox(height: 8),
              _Bone(width: 160, height: 12),
              SizedBox(height: 20),
              _Bone(width: 140, height: 44, radius: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bone extends StatelessWidget {
  const _Bone({required this.width, required this.height, this.radius = 8});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class ProfileEmptyState extends StatelessWidget {
  const ProfileEmptyState({super.key, this.onSetUp});

  final VoidCallback? onSetUp;

  @override
  Widget build(BuildContext context) {
    return _MessageCard(
      icon: Icons.person_outline,
      title: 'No profile yet',
      body: 'Set up your profile so it is ready whenever you need it.',
      action: FilledButton.icon(
        onPressed: onSetUp,
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Set up profile'),
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
    );
  }
}

class ProfileErrorState extends StatelessWidget {
  const ProfileErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _MessageCard(
      icon: Icons.error_outline,
      iconColor: Theme.of(context).colorScheme.error,
      title: "Couldn't load your profile",
      body: message,
      action: onRetry == null
          ? null
          : OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.body,
    this.iconColor,
    this.action,
  });

  final IconData icon;
  final Color? iconColor;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return ProfileCardShell(
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: cs.surfaceContainerHighest,
            child: Icon(icon, size: 32, color: iconColor ?? cs.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}
```

### widgets/discard_changes_dialog.dart

```dart
import 'package:flutter/material.dart';

/// Returns true when the user chooses to discard.
Future<bool> showDiscardChangesDialog(BuildContext context) async {
  final cs = Theme.of(context).colorScheme;
  final discard = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Discard changes?'),
      content: const Text('Your edits to your profile will not be saved.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Keep editing'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: cs.error,
            foregroundColor: cs.onError,
          ),
          child: const Text('Discard'),
        ),
      ],
    ),
  );
  return discard ?? false;
}
```

### screens/profile_screen.dart

```dart
import 'package:flutter/material.dart';

import '../models/profile_view_data.dart';
import '../widgets/profile_back_button.dart';
import '../widgets/profile_header_card.dart';
import '../widgets/profile_state_views.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.state,
    this.onEditProfile,
    this.onSetUpProfile,
    this.onRetry,
  });

  final ProfileViewState state;
  final VoidCallback? onEditProfile;
  final VoidCallback? onSetUpProfile;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (canPop) ...[
                      const ProfileBackButton(),
                      const SizedBox(height: 16),
                    ],
                    Semantics(
                      header: true,
                      child: Text(
                        'Profile',
                        style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverToBoxAdapter(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _buildBody(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() => switch (state) {
        ProfileLoading() =>
          const ProfileHeaderSkeleton(key: ValueKey('profile-loading')),
        ProfileEmpty() => ProfileEmptyState(
            key: const ValueKey('profile-empty'),
            onSetUp: onSetUpProfile,
          ),
        ProfileLoaded(:final profile) => ProfileHeaderCard(
            key: const ValueKey('profile-loaded'),
            profile: profile,
            onEdit: onEditProfile,
          ),
        ProfileError(:final message) => ProfileErrorState(
            key: const ValueKey('profile-error'),
            message: message,
            onRetry: onRetry,
          ),
      };
}
```

### screens/edit_profile_screen.dart

```dart
import 'package:flutter/material.dart';

import '../models/profile_view_data.dart';
import '../widgets/discard_changes_dialog.dart';

/// Validator hooks. Rules are supplied by the validation skill; defaults are none.
@immutable
class EditProfileValidators {
  const EditProfileValidators({this.name, this.email, this.role, this.location});

  final FormFieldValidator<String>? name;
  final FormFieldValidator<String>? email;
  final FormFieldValidator<String>? role;
  final FormFieldValidator<String>? location;
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    this.initial,
    required this.onSubmit,
    this.validators = const EditProfileValidators(),
  });

  /// Null = first-time "Set up profile" mode.
  final ProfileViewData? initial;

  /// Persist the values. Throw to signal failure; the screen shows a SnackBar.
  /// On success the screen pops with the saved [ProfileViewData].
  final Future<void> Function(ProfileViewData values) onSubmit;

  final EditProfileValidators validators;

  bool get isSetUp => initial == null;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _role;
  late final TextEditingController _location;
  late final Listenable _fields;
  late ProfileViewData _baseline;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _baseline = widget.initial ?? const ProfileViewData(name: '');
    _name = TextEditingController(text: _baseline.name);
    _email = TextEditingController(text: _baseline.email ?? '');
    _role = TextEditingController(text: _baseline.role ?? '');
    _location = TextEditingController(text: _baseline.location ?? '');
    _fields = Listenable.merge([_name, _email, _role, _location]);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _role.dispose();
    _location.dispose();
    super.dispose();
  }

  ProfileViewData get _current => ProfileViewData(
        name: _name.text.trim(),
        email: _email.text.trim(),
        role: _role.text.trim(),
        location: _location.text.trim(),
      );

  // == on ProfileViewData normalizes blanks, so '' and null compare equal.
  bool get _isDirty => _current != _baseline;

  Future<void> _submit() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final values = _current;
    setState(() => _isSaving = true);
    try {
      await widget.onSubmit(values);
      if (!mounted) return;
      _baseline = values;
      Navigator.of(context).pop(values);
    } catch (error) {
      debugPrint('Profile save failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't save your profile. Please try again.")),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _onPopInvoked(bool didPop, Object? result) async {
    if (didPop || _isSaving) return;
    final discard = await showDiscardChangesDialog(context);
    // Navigator.pop bypasses PopScope, so this does not re-trigger the prompt.
    if (discard && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _fields,
      builder: (context, _) {
        final isDirty = _isDirty;
        return PopScope<Object?>(
          canPop: !isDirty && !_isSaving,
          onPopInvokedWithResult: _onPopInvoked,
          child: Scaffold(
            appBar: AppBar(
              title: Text(widget.isSetUp ? 'Set up profile' : 'Edit profile'),
            ),
            body: SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TextFormField(
                      controller: _name,
                      enabled: !_isSaving,
                      validator: widget.validators.name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _email,
                      enabled: !_isSaving,
                      validator: widget.validators.email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _role,
                      enabled: !_isSaving,
                      validator: widget.validators.role,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Role or title',
                        prefixIcon: Icon(Icons.work_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _location,
                      enabled: !_isSaving,
                      validator: widget.validators.location,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (isDirty) _submit();
                      },
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: isDirty && !_isSaving ? _submit : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                      ),
                      child: _isSaving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(widget.isSetUp ? 'Create profile' : 'Save changes'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
```

### test/features/profile/presentation/profile_ui_test.dart

Replace `<app_package>` with the `name:` from `pubspec.yaml`.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:<app_package>/features/profile/presentation/models/profile_view_data.dart';
import 'package:<app_package>/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:<app_package>/features/profile/presentation/screens/profile_screen.dart';

Widget _app(Widget home) => MaterialApp(home: home);

Widget _launcher(Widget Function() screen) => MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => screen())),
            child: const Text('open'),
          ),
        ),
      ),
    );

void main() {
  group('ProfileViewData', () {
    test('initials skip suffixes and middle names', () {
      expect(const ProfileViewData(name: 'Charles Henry M. Tinoy Jr.').initials, 'CT');
    });
    test('single word and empty name', () {
      expect(const ProfileViewData(name: 'juan').initials, 'J');
      expect(const ProfileViewData(name: '   ').initials, '?');
    });
    test('blank optional fields equal null', () {
      expect(
        const ProfileViewData(name: 'A', email: '  '),
        const ProfileViewData(name: 'A'),
      );
    });
  });

  group('ProfileScreen', () {
    testWidgets('loading exposes a semantics label', (tester) async {
      await tester.pumpWidget(_app(const ProfileScreen(state: ProfileLoading())));
      expect(find.bySemanticsLabel('Loading profile'), findsOneWidget);
    });

    testWidgets('empty state triggers set up', (tester) async {
      var tapped = false;
      await tester.pumpWidget(_app(ProfileScreen(
        state: const ProfileEmpty(),
        onSetUpProfile: () => tapped = true,
      )));
      await tester.tap(find.text('Set up profile'));
      expect(tapped, isTrue);
    });

    testWidgets('loaded shows data and hides missing meta', (tester) async {
      var edited = false;
      await tester.pumpWidget(_app(ProfileScreen(
        state: const ProfileLoaded(ProfileViewData(name: 'Juan Dela Cruz')),
        onEditProfile: () => edited = true,
      )));
      expect(find.text('Juan Dela Cruz'), findsOneWidget);
      expect(find.text('JC'), findsOneWidget);
      expect(find.byIcon(Icons.location_on_outlined), findsNothing);
      await tester.tap(find.text('Edit Profile'));
      expect(edited, isTrue);
    });

    testWidgets('error shows retry', (tester) async {
      var retried = false;
      await tester.pumpWidget(_app(ProfileScreen(
        state: const ProfileError('Database unavailable'),
        onRetry: () => retried = true,
      )));
      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
    });
  });

  group('EditProfileScreen', () {
    testWidgets('save is disabled until something changes', (tester) async {
      await tester.pumpWidget(_app(EditProfileScreen(
        initial: const ProfileViewData(name: 'Juan'),
        onSubmit: (_) async {},
      )));
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('dirty form asks before leaving and can discard', (tester) async {
      await tester.pumpWidget(_launcher(() => EditProfileScreen(
            initial: const ProfileViewData(name: 'Juan'),
            onSubmit: (_) async {},
          )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Juan Dela Cruz');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);

      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('clean form leaves without prompt', (tester) async {
      await tester.pumpWidget(_launcher(() => EditProfileScreen(
            initial: const ProfileViewData(name: 'Juan'),
            onSubmit: (_) async {},
          )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('submit sends trimmed values and pops', (tester) async {
      ProfileViewData? submitted;
      await tester.pumpWidget(_launcher(() => EditProfileScreen(
            onSubmit: (values) async => submitted = values,
          )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Set up profile'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Name'), '  Juan  ');
      await tester.pump();
      await tester.tap(find.text('Create profile'));
      await tester.pumpAndSettle();

      expect(submitted?.displayName, 'Juan');
      expect(submitted?.displayEmail, isNull);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('failed submit keeps screen open and shows snackbar', (tester) async {
      await tester.pumpWidget(_app(EditProfileScreen(
        onSubmit: (_) async => throw Exception('disk full'),
      )));
      await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Juan');
      await tester.pump();
      await tester.tap(find.text('Create profile'));
      await tester.pumpAndSettle();
      expect(find.textContaining("Couldn't save"), findsOneWidget);
      expect(find.text('Create profile'), findsOneWidget);
    });
  });
}
```

## Integration contract (for the later wiring, not this skill)

The data layer only needs to produce a `ProfileViewState` and handle callbacks, for example:

```
Drift row ──map──▶ ProfileViewData ──▶ ProfileLoaded
no row             ─────────────────▶ ProfileEmpty
AsyncValue.loading ─────────────────▶ ProfileLoading
AsyncValue.error   ─────────────────▶ ProfileError(message)
onSubmit(values)   ──▶ notifier.save(values) (throws on failure)
```

## Review checklist

- [ ] No imports of riverpod, drift, or go_router under `presentation/`
- [ ] No hardcoded `Color(...)` / `Colors.*`. Light and dark both look correct
- [ ] Long name/email/location ellipsize. Text scale 1.3 does not overflow
- [ ] Switch over `ProfileViewState` is exhaustive (no `default`)
- [ ] Back with unsaved edits shows the prompt; back when clean does not; back while saving is blocked
- [ ] Save button disabled when clean or saving
- [ ] Controllers disposed
- [ ] `flutter analyze` clean, all profile tests pass