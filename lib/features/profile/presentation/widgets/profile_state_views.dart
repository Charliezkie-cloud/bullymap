import 'package:bullymap/features/profile/presentation/widgets/profile_card_shell.dart';
import 'package:flutter/material.dart';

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
              SizedBox(height: 20),
              _Bone(width: 160, height: 48, radius: 24),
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
