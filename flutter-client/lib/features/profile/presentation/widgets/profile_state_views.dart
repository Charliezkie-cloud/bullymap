import 'package:bullymap/features/profile/presentation/models/profile_view_data.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_card_shell.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_details_card.dart';
import 'package:bullymap/features/profile/presentation/widgets/profile_identity_card.dart';
import 'package:bullymap/widgets/skeleton_views.dart';
import 'package:material_ui/material_ui.dart';

final _skeletonProfile = ProfileViewData(
  firstName: 'Skeleton',
  middleName: 'M.',
  lastName: 'Profile',
  email: 'skeleton@example.com',
  phone: '+63 917 000 0000',
  birthDate: DateTime(1990, 1, 5),
  location: 'Skeleton City',
);

class ProfileHeaderSkeleton extends StatelessWidget {
  const ProfileHeaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading profile',
      container: true,
      child: ExcludeSemantics(
        child: DelayedSkeleton(
          child: AppSkeleton(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProfileIdentityCard(profile: _skeletonProfile),
                ProfileDetailsCard(profile: _skeletonProfile),
              ],
            ),
          ),
        ),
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
      body:
          'Create an account to set up your profile and unlock location history and favorites.',
      action: FilledButton.icon(
        onPressed: onSetUp,
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Set up profile'),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: const StadiumBorder(),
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
          : OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Try again'),
            ),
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
    final colorScheme = theme.colorScheme;

    return ProfileCardShell(
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: colorScheme.surfaceContainerHighest,
            child: Icon(
              icon,
              size: 32,
              color: iconColor ?? colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, child: action),
          ],
        ],
      ),
    );
  }
}
