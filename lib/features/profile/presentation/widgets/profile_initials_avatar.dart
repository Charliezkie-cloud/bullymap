import 'package:material_ui/material_ui.dart';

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
    final colorScheme = theme.colorScheme;

    // Decorative: the name below the avatar is already announced.
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colorScheme.primaryContainer,
        ),
        child: Text(
          initials,
          // Fixed-size circle: cap scaling so initials never overflow.
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: 1.3),
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: size * 0.36,
            fontWeight: FontWeight.w700,
            color: colorScheme.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}
