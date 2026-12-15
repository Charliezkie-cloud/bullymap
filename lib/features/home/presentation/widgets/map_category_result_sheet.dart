import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/widgets/skeleton_views.dart';
import 'package:material_ui/material_ui.dart';

const _skeletonLocations = <PinnedLocation>[
  PinnedLocation(
    name: 'Skeleton Bakery',
    address: '123 Skeleton Street, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
  ),
  PinnedLocation(
    name: 'Skeleton Eatery',
    address: '45 Skeleton Avenue, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
  ),
  PinnedLocation(
    name: 'Skeleton Grocery',
    address: '8 Skeleton Road, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
  ),
  PinnedLocation(
    name: 'Skeleton Repair Shop',
    address: '210 Skeleton Boulevard, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
  ),
  PinnedLocation(
    name: 'Skeleton Salon',
    address: '77 Skeleton Lane, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
  ),
  PinnedLocation(
    name: 'Skeleton Lodging',
    address: '19 Skeleton Drive, Skeleton City',
    latitude: 10.3157,
    longitude: 123.8854,
  ),
];

class MapCategoryResultSheet extends StatelessWidget {
  // Constants
  final String title;
  final List<PinnedLocation> locations;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onClose;
  final VoidCallback onRetry;
  final ValueChanged<PinnedLocation> onSelected;
  final VoidCallback onAdvertise;
  final ScrollController scrollController;
  final Widget? ad;

  const MapCategoryResultSheet({
    super.key,
    required this.title,
    required this.locations,
    required this.onClose,
    required this.onRetry,
    required this.onSelected,
    required this.onAdvertise,
    required this.scrollController,
    this.isLoading = false,
    this.errorMessage,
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
                        title,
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

              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return DelayedSkeleton(
        child: AppSkeleton(
          child: _CategoryLocationList(
            locations: _skeletonLocations,
            scrollController: scrollController,
            onSelected: onSelected,
          ),
        ),
      );
    }

    final error = errorMessage;
    if (error != null) {
      return _buildScrollableMessage(
        _MessageView(
          icon: Icons.error_outline,
          title: "Couldn't load partner locations",
          body: error,
          action: OutlinedButton(
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ),
      );
    }

    if (locations.isEmpty) {
      return _buildScrollableMessage(
        _MessageView(
          icon: Icons.storefront_outlined,
          title: 'No partner locations here yet.',
          body: 'Know a business that belongs here?',
          action: FilledButton.icon(
            onPressed: onAdvertise,
            icon: const Icon(Icons.add_business_outlined, size: 18),
            label: const Text('Want to advertise your location?'),
          ),
        ),
      );
    }

    return _CategoryLocationList(
      locations: locations,
      scrollController: scrollController,
      onSelected: onSelected,
      onAdvertise: onAdvertise,
      ad: ad,
    );
  }

  // The message states need a scrollable wired to the sheet's controller,
  // otherwise their drag gestures cannot resize the DraggableScrollableSheet.
  Widget _buildScrollableMessage(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _LocationLogo extends StatelessWidget {
  // Constants
  final String? logoUrl;

  static const double _size = 40;
  static const double _radius = 8;

  const _LocationLogo({required this.logoUrl});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final url = logoUrl?.trim() ?? '';
    final parsed = Uri.tryParse(url);
    final canLoad =
        url.isNotEmpty &&
        parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https') &&
        parsed.host.isNotEmpty;

    if (!canLoad) {
      return const SizedBox.square(
        dimension: _size,
        child: Center(child: Icon(Icons.place_outlined)),
      );
    }

    return SizedBox.square(
      dimension: _size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: ColoredBox(
          color: colors.surfaceContainerHighest,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            cacheWidth: (_size * MediaQuery.devicePixelRatioOf(context))
                .round(),
            excludeFromSemantics: true,
            loadingBuilder: (context, child, progress) => progress == null
                ? child
                : const Center(child: Icon(Icons.place_outlined)),
            errorBuilder: (context, error, stackTrace) =>
                const Center(child: Icon(Icons.place_outlined)),
          ),
        ),
      ),
    );
  }
}

class _CategoryLocationList extends StatelessWidget {
  // Constants
  final List<PinnedLocation> locations;
  final ScrollController scrollController;
  final ValueChanged<PinnedLocation> onSelected;
  final VoidCallback? onAdvertise;
  final Widget? ad;

  const _CategoryLocationList({
    required this.locations,
    required this.scrollController,
    required this.onSelected,
    this.onAdvertise,
    this.ad,
  });

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final advertise = onAdvertise;
    final leadingItemCount = advertise == null ? 0 : 1;
    final adWidget = ad;
    final hasAd = adWidget != null && locations.isNotEmpty;

    return ListView.separated(
      controller: scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: locations.length + leadingItemCount + (hasAd ? 1 : 0),
      padding: EdgeInsets.zero,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        if (hasAd && index == locations.length + leadingItemCount) {
          return Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: adWidget,
          );
        }

        if (advertise != null && index == 0) {
          return _AdvertiseTile(onPressed: advertise);
        }

        final location = locations[index - leadingItemCount];
        final phone = location.phone;

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: _LocationLogo(logoUrl: location.logoUrl),
          title: Text(
            location.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                location.address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (phone != null && phone.trim().isNotEmpty)
                Text(phone, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
          isThreeLine: phone != null && phone.trim().isNotEmpty,
          onTap: () => onSelected(location),
        );
      },
    );
  }
}

class _AdvertiseTile extends StatelessWidget {
  // Constants
  final VoidCallback onPressed;

  const _AdvertiseTile({required this.onPressed});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      tileColor: colors.surfaceContainerHighest,
      leading: Icon(Icons.add_business_outlined, color: colors.primary),
      title: const Text('Want to advertise your location?'),
      subtitle: const Text('Always open for location advertisement.'),
      trailing: Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
      onTap: onPressed,
    );
  }
}

class _MessageView extends StatelessWidget {
  // Constants
  final IconData icon;
  final String title;
  final String body;
  final Widget action;

  const _MessageView({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
  });

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: colors.surfaceContainerHighest,
            child: Icon(icon, size: 32, color: colors.onSurfaceVariant),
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
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: action),
        ],
      ),
    );
  }
}
