import 'package:bullymap/data/models/user_place.dart';
import 'package:bullymap/features/profile/presentation/models/profile_view_data.dart';
import 'package:material_ui/material_ui.dart';

class UserPlaceTile extends StatelessWidget {
  const UserPlaceTile({
    super.key,
    required this.place,
    this.showTimestamp = false,
    this.onTap,
    this.onRemove,
    this.removeTooltip = 'Remove from favorites',
  });

  final UserPlace place;
  final bool showTimestamp;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final String removeTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final address = place.address?.trim() ?? '';
    final onRemove = this.onRemove;

    Widget? trailing;
    if (onRemove != null) {
      trailing = IconButton(
        onPressed: onRemove,
        tooltip: removeTooltip,
        icon: const Icon(Icons.delete_outline),
      );
    } else if (showTimestamp) {
      trailing = Text(
        _formatWhen(place.timestamp),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      dense: true,
      title: Text(place.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: address.isEmpty
          ? null
          : Text(address, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: trailing,
    );
  }

  String _formatWhen(DateTime timestamp) {
    final today = DateUtils.dateOnly(DateTime.now());
    final day = DateUtils.dateOnly(timestamp);
    final difference = today.difference(day).inDays;

    if (difference == 0) return 'Today';
    if (difference == 1) return 'Yesterday';
    return ProfileViewData.formatDate(timestamp);
  }
}
