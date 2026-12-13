import 'package:bullymap/data/models/saved_place.dart';
import 'package:bullymap/features/profile/presentation/widgets/saved_place_tile.dart';
import 'package:bullymap/widgets/skeleton_views.dart';
import 'package:material_ui/material_ui.dart';

final _skeletonFavorites = <SavedPlace>[
  SavedPlace(
    id: 'skeleton-favorite-1',
    name: 'Skeleton Cafe',
    address: '123 Skeleton Street, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
    timestamp: DateTime(2026, 12, 8),
  ),
  SavedPlace(
    id: 'skeleton-favorite-2',
    name: 'Skeleton Hotel',
    address: '45 Skeleton Avenue, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
    timestamp: DateTime(2026, 12, 7),
  ),
];

final _skeletonHistory = <SavedPlace>[
  SavedPlace(
    id: 'skeleton-history-1',
    name: 'Skeleton Market',
    address: '8 Skeleton Road, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
    timestamp: DateTime(2026, 12, 8),
  ),
  SavedPlace(
    id: 'skeleton-history-2',
    name: 'Skeleton Pharmacy',
    address: '210 Skeleton Boulevard, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
    timestamp: DateTime(2026, 12, 7),
  ),
  SavedPlace(
    id: 'skeleton-history-3',
    name: 'Skeleton Bakery',
    address: '77 Skeleton Lane, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
    timestamp: DateTime(2026, 12, 6),
  ),
];

class ProfilePlacesCard extends StatelessWidget {
  const ProfilePlacesCard({
    super.key,
    this.favorites = const [],
    this.history = const [],
    this.errorMessage,
    this.onRetry,
    this.onPlaceTap,
    this.onRemoveFavorite,
    this.onViewAll,
  });

  final List<SavedPlace> favorites;
  final List<SavedPlace> history;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final ValueChanged<SavedPlace>? onPlaceTap;
  final ValueChanged<SavedPlace>? onRemoveFavorite;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorMessage = this.errorMessage;
    final onViewAll = this.onViewAll;
    final hasPlaces = favorites.isNotEmpty || history.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(
              'Places',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: errorMessage != null
                ? _PlacesError(message: errorMessage, onRetry: onRetry)
                : Column(
                    children: [
                      _PlacesSection(
                        title: 'Favorites',
                        icon: Icons.star_rounded,
                        places: favorites,
                        emptyMessage: 'No favorite places yet.',
                        onPlaceTap: onPlaceTap,
                        onRemove: onRemoveFavorite,
                      ),
                      const Divider(height: 1),
                      _PlacesSection(
                        title: 'Recent history',
                        icon: Icons.history,
                        places: history,
                        emptyMessage: 'No recent places yet.',
                        showTimestamp: true,
                        onPlaceTap: onPlaceTap,
                      ),
                      if (onViewAll != null && hasPlaces) ...[
                        const Divider(height: 1),
                        _ViewAllRow(onPressed: onViewAll),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class ProfilePlacesCardSkeleton extends StatelessWidget {
  const ProfilePlacesCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading places',
      container: true,
      child: ExcludeSemantics(
        child: DelayedSkeleton(
          child: AppSkeleton(
            child: ProfilePlacesCard(
              favorites: _skeletonFavorites,
              history: _skeletonHistory,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlacesSection extends StatelessWidget {
  const _PlacesSection({
    required this.title,
    required this.icon,
    required this.places,
    required this.emptyMessage,
    this.showTimestamp = false,
    this.onPlaceTap,
    this.onRemove,
  });

  final String title;
  final IconData icon;
  final List<SavedPlace> places;
  final String emptyMessage;
  final bool showTimestamp;
  final ValueChanged<SavedPlace>? onPlaceTap;
  final ValueChanged<SavedPlace>? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final onPlaceTap = this.onPlaceTap;
    final onRemove = this.onRemove;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Row(
            children: [
              Icon(icon, size: 18, color: colors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (places.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Text(
              emptyMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          )
        else
          ...places.map(
            (place) => SavedPlaceTile(
              place: place,
              showTimestamp: showTimestamp,
              onTap: onPlaceTap == null ? null : () => onPlaceTap(place),
              onRemove: onRemove == null ? null : () => onRemove(place),
            ),
          ),
      ],
    );
  }
}

class _ViewAllRow extends StatelessWidget {
  const _ViewAllRow({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListTile(
      onTap: onPressed,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      dense: true,
      title: Text(
        'View all',
        style: theme.textTheme.titleSmall?.copyWith(
          color: colors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: Icon(Icons.chevron_right, color: colors.primary),
    );
  }
}

class _PlacesError extends StatelessWidget {
  const _PlacesError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ],
      ),
    );
  }
}
