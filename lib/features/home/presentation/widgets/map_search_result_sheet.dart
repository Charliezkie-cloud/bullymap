import 'package:bullymap/features/home/data/models/location_suggestion.dart';
import 'package:bullymap/widgets/skeleton_views.dart';
import 'package:material_ui/material_ui.dart';

const _skeletonSuggestions = <LocationSuggestion>[
  LocationSuggestion(
    mapboxId: 'skeleton-1',
    name: 'Skeleton Coffee Shop',
    placeFormatted: '123 Skeleton Street, Skeleton City',
  ),
  LocationSuggestion(
    mapboxId: 'skeleton-2',
    name: 'Skeleton Restaurant',
    placeFormatted: '45 Skeleton Avenue, Skeleton City',
  ),
  LocationSuggestion(
    mapboxId: 'skeleton-3',
    name: 'Skeleton Pharmacy',
    placeFormatted: '8 Skeleton Road, Skeleton City',
  ),
  LocationSuggestion(
    mapboxId: 'skeleton-4',
    name: 'Skeleton Market',
    placeFormatted: '210 Skeleton Boulevard, Skeleton City',
  ),
  LocationSuggestion(
    mapboxId: 'skeleton-5',
    name: 'Skeleton Hardware',
    placeFormatted: '77 Skeleton Lane, Skeleton City',
  ),
  LocationSuggestion(
    mapboxId: 'skeleton-6',
    name: 'Skeleton Hotel',
    placeFormatted: '19 Skeleton Drive, Skeleton City',
  ),
];

class MapSearchResultSheet extends StatelessWidget {
  // Constants
  final List<LocationSuggestion> suggestions;
  final bool isLoading;
  final ValueChanged<LocationSuggestion>? onSelected;
  final VoidCallback onClose;
  final ScrollController scrollController;
  final Widget? ad;

  const MapSearchResultSheet({
    super.key,
    required this.suggestions,
    required this.onClose,
    required this.scrollController,
    this.onSelected,
    this.isLoading = false,
    this.ad,
  });

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      elevation: 8,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close),
                  tooltip: 'Close',
                  visualDensity: VisualDensity.compact,
                ),
              ),

              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Search Results',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'By Nearest Location',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Expanded(
                child: isLoading
                    ? DelayedSkeleton(
                        child: AppSkeleton(
                          child: _SearchResultList(
                            suggestions: _skeletonSuggestions,
                            scrollController: scrollController,
                          ),
                        ),
                      )
                    : _SearchResultList(
                        suggestions: suggestions,
                        scrollController: scrollController,
                        onSelected: onSelected,
                        ad: ad,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchResultList extends StatelessWidget {
  // Constants
  final List<LocationSuggestion> suggestions;
  final ScrollController scrollController;
  final ValueChanged<LocationSuggestion>? onSelected;
  final Widget? ad;

  const _SearchResultList({
    required this.suggestions,
    required this.scrollController,
    this.onSelected,
    this.ad,
  });

  // Widget methods
  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) {
      return const Center(child: Text('No results found'));
    }

    final adWidget = ad;

    return ListView.separated(
      controller: scrollController,
      itemCount: suggestions.length + (adWidget == null ? 0 : 1),
      padding: EdgeInsets.zero,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        if (adWidget != null && index == suggestions.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: adWidget,
          );
        }

        final item = suggestions[index];

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: const Icon(Icons.place_outlined),
          title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: item.placeFormatted.isEmpty
              ? null
              : Text(
                  item.placeFormatted,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
          onTap: onSelected == null ? null : () => onSelected!(item),
        );
      },
    );
  }
}
