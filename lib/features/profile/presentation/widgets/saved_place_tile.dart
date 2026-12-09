import 'package:bullymap/data/models/saved_place.dart';
import 'package:bullymap/features/profile/presentation/models/profile_view_data.dart';
import 'package:flutter/material.dart';

class SavedPlaceTile extends StatelessWidget {
  const SavedPlaceTile({
    super.key,
    required this.place,
    this.showTimestamp = false,
    this.onTap,
  });

  final SavedPlace place;
  final bool showTimestamp;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final address = place.address?.trim() ?? '';

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      dense: true,
      title: Text(place.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: address.isEmpty
          ? null
          : Text(address, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: showTimestamp
          ? Text(
              _formatWhen(place.timestamp),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : null,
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
