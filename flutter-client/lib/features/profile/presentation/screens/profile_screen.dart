import 'dart:async';

import 'package:bullymap/app/routes.dart';
import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/data/models/user_place.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/data/repositories/user_places_repository.dart';
import 'package:bullymap/features/profile/presentation/models/profile_view_data.dart';
import 'package:bullymap/features/profile/presentation/place_navigation.dart';
import 'package:bullymap/features/profile/presentation/screens/change_password_screen.dart';
import 'package:bullymap/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:bullymap/features/profile/presentation/screens/places_screen.dart';
import 'package:bullymap/features/profile/presentation/widgets/account_action.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_details_card.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_identity_card.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_places_card.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_state_views.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ProfileScreen extends StatefulWidget {
  final String title;
  final ProfileRepository? repository;
  final UserPlacesRepository? placesRepository;
  final AuthSession? authSession;

  const ProfileScreen({
    super.key,
    required this.title,
    this.repository,
    this.placesRepository,
    this.authSession,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileRepository _repository;
  late final UserPlacesRepository _placesRepository;
  late final AuthSession _authSession;
  int _loadId = 0;
  StreamSubscription<List<UserPlace>>? _favoritesSub;
  StreamSubscription<List<UserPlace>>? _historySub;
  List<UserPlace>? _favorites;
  List<UserPlace>? _history;
  String? _placesError;
  ProfileViewState _state = const ProfileLoading();

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ProfileRepository.instance;
    _placesRepository =
        widget.placesRepository ?? UserPlacesRepository.instance;
    _authSession = widget.authSession ?? AuthSession.instance;
    _authSession.state.addListener(_onAuthChanged);
    _watchPlaces();
    _load();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    setState(() {
      _favorites = null;
      _history = null;
      _placesError = null;
    });
    _watchPlaces();
    _load();
  }

  Future<void> _load() async {
    final loadId = ++_loadId;
    if (_state is! ProfileLoading) {
      setState(() => _state = const ProfileLoading());
    }

    try {
      final profile = await _repository.getProfile();
      if (!mounted || loadId != _loadId) return;
      setState(() {
        _state = profile == null
            ? const ProfileEmpty()
            : ProfileLoaded(ProfileViewData.fromProfile(profile));
      });
    } on ProfileDataException catch (error) {
      if (!mounted || loadId != _loadId) return;
      setState(() => _state = ProfileError(error.message));
    } catch (error) {
      debugPrint('Profile load failed: $error');
      if (!mounted || loadId != _loadId) return;
      setState(
        () => _state = const ProfileError(
          "Couldn't load your profile. Please try again.",
        ),
      );
    }
  }

  void _watchPlaces() {
    _favoritesSub?.cancel();
    _historySub?.cancel();

    _favoritesSub = _placesRepository.watchFavorites().listen(
      (places) {
        if (!mounted) return;
        setState(() => _favorites = places);
      },
      onError: (Object error) {
        debugPrint('Favorites load failed: $error');
        if (!mounted) return;
        setState(() => _placesError = "Couldn't load your places.");
      },
    );

    _historySub = _placesRepository.watchHistory().listen(
      (places) {
        if (!mounted) return;
        setState(() => _history = places);
      },
      onError: (Object error) {
        debugPrint('History load failed: $error');
        if (!mounted) return;
        setState(() => _placesError = "Couldn't load your places.");
      },
    );
  }

  void _retryPlaces() {
    setState(() {
      _favorites = null;
      _history = null;
      _placesError = null;
    });
    _watchPlaces();
  }

  void _openAllPlaces() {
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (context) => const PlacesScreen()));
  }

  Future<void> _removeFavorite(UserPlace place) async {
    try {
      await _placesRepository.removeFavorite(place.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Removed from favorites')));
    } catch (error) {
      debugPrint('Favorite removal failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't remove this favorite. Please try again."),
        ),
      );
    }
  }

  Future<void> _openEditor([ProfileViewData? initial]) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) =>
            EditProfileScreen(initial: initial, onSubmit: _save),
      ),
    );
  }

  Future<void> _openChangePassword() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) =>
            ChangePasswordScreen(onSubmit: _changePassword),
      ),
    );
    if (!mounted || changed != true) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Password changed')));
  }

  Future<void> _changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
    } on ProfileDataException catch (error) {
      throw ChangePasswordException(
        error.message,
        fieldErrors: error.fieldErrors,
      );
    }
  }

  Future<void> _openSignIn() async {
    await context.push<bool>(Routes.signIn);
  }

  Future<void> _openSignUp() async {
    await context.push<bool>(Routes.signUp);
  }

  Future<void> _signOut() async {
    await _authSession.signOut();
  }

  Future<void> _save(ProfileViewData values) async {
    try {
      final saved = await _repository.saveProfile(values.toProfile());
      if (!mounted) return;
      setState(
        () => _state = ProfileLoaded(ProfileViewData.fromProfile(saved)),
      );
    } on ProfileDataException catch (error) {
      throw ProfileSaveException(
        error.message,
        fieldErrors: error.fieldErrors,
      );
    }
  }

  @override
  void dispose() {
    _authSession.state.removeListener(_onAuthChanged);
    _favoritesSub?.cancel();
    _historySub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          // Bottom padding keeps the last card above the floating nav bar.
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 120),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ProfileAccountAction(
                  session: _authSession,
                  onSignIn: _openSignIn,
                  onSignUp: _openSignUp,
                  onSignOut: _signOut,
                ),
              ],
            ),
            const SizedBox(height: 24),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _buildBody(),
            ),
            _buildPlacesCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildPlacesCard() {
    if (_state is! ProfileLoaded) return const SizedBox.shrink();

    final errorMessage = _placesError;
    if (errorMessage != null) {
      return ProfilePlacesCard(
        errorMessage: errorMessage,
        onRetry: _retryPlaces,
      );
    }

    final favorites = _favorites;
    final history = _history;
    if (favorites == null || history == null) {
      return const ProfilePlacesCardSkeleton();
    }

    return ProfilePlacesCard(
      favorites: favorites,
      history: history,
      onPlaceTap: (place) => openPlaceOnMap(context, place),
      onRemoveFavorite: _removeFavorite,
      onViewAll: _openAllPlaces,
    );
  }

  Widget _buildBody() {
    return switch (_state) {
      ProfileLoading() => const ProfileHeaderSkeleton(
        key: ValueKey('profile-loading'),
      ),
      ProfileEmpty() => ProfileEmptyState(
        key: const ValueKey('profile-empty'),
        onSetUp: _openSignUp,
      ),
      ProfileLoaded(:final profile) => Column(
        key: const ValueKey('profile-loaded'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileIdentityCard(
            profile: profile,
            onEdit: () => _openEditor(profile),
            onChangePassword: _authSession.isSignedIn
                ? _openChangePassword
                : null,
          ),
          ProfileDetailsCard(profile: profile),
        ],
      ),
      ProfileError(:final message) => ProfileErrorState(
        key: const ValueKey('profile-error'),
        message: message,
        onRetry: _load,
      ),
    };
  }
}
