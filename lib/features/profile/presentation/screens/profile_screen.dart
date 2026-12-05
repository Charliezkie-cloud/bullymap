import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/features/profile/presentation/models/profile_view_data.dart';
import 'package:bullymap/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_details_card.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_identity_card.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_state_views.dart';
import 'package:flutter/material.dart';

class ProfileScreen extends StatefulWidget {
  final String title;
  final ProfileRepository? repository;

  const ProfileScreen({super.key, required this.title, this.repository});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final ProfileRepository _repository;
  ProfileViewState _state = const ProfileLoading();

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ProfileRepository.instance;
    _load();
  }

  Future<void> _load() async {
    if (_state is! ProfileLoading) {
      setState(() => _state = const ProfileLoading());
    }

    try {
      final profile = await _repository.getProfile();
      if (!mounted) return;
      setState(() {
        _state = profile == null
            ? const ProfileEmpty()
            : ProfileLoaded(ProfileViewData.fromProfile(profile));
      });
    } on ProfileDataException catch (error) {
      if (!mounted) return;
      setState(() => _state = ProfileError(error.message));
    } catch (error) {
      debugPrint('Profile load failed: $error');
      if (!mounted) return;
      setState(
        () => _state = const ProfileError(
          "Couldn't load your profile. Please try again.",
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

  Future<void> _save(ProfileViewData values) async {
    try {
      final saved = await _repository.saveProfile(values.toProfile());
      if (!mounted) return;
      setState(
        () => _state = ProfileLoaded(ProfileViewData.fromProfile(saved)),
      );
    } on ProfileDataException catch (error) {
      throw ProfileSaveException(error.message);
    }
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
            Text(
              widget.title,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _buildBody(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    return switch (_state) {
      ProfileLoading() => const ProfileHeaderSkeleton(
        key: ValueKey('profile-loading'),
      ),
      ProfileEmpty() => ProfileEmptyState(
        key: const ValueKey('profile-empty'),
        onSetUp: () => _openEditor(),
      ),
      ProfileLoaded(:final profile) => Column(
        key: const ValueKey('profile-loaded'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileIdentityCard(
            profile: profile,
            onEdit: () => _openEditor(profile),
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
