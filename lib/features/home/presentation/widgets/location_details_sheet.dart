import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/widgets/location_logo.dart';
import 'package:bullymap/widgets/banner_ad_skeleton.dart';
import 'package:bullymap/widgets/skeleton_views.dart';
import 'package:material_ui/material_ui.dart';

const _skeletonLocation = PinnedLocation(
  name: 'Skeleton Place',
  address: '123 Skeleton Street, Skeleton City',
  latitude: 10.3157,
  longitude: 123.8854,
  phone: '09171234567',
  email: 'skeleton@example.com',
  isCustomLocation: true,
);

void _ignoreStartNavigation(PinnedLocation location) {}

void _ignoreLocationAction(PinnedLocation location) {}

class LocationDetailsSheet extends StatelessWidget {
  // Constants
  final PinnedLocation? location;
  final ValueChanged<PinnedLocation> onStartNavigation;
  final ValueChanged<PinnedLocation>? onCall;
  final ValueChanged<PinnedLocation>? onCopyEmail;
  final ValueChanged<PinnedLocation>? onShare;
  final VoidCallback onClose;
  final ScrollController scrollController;
  final bool isLoading;
  final bool isFavorite;
  final bool isFavoriteLoading;
  final VoidCallback? onToggleFavorite;
  final Widget? ad;

  const LocationDetailsSheet({
    super.key,
    required this.location,
    required this.isLoading,
    required this.onClose,
    required this.onStartNavigation,
    required this.scrollController,
    this.onCall,
    this.onCopyEmail,
    this.onShare,
    this.isFavorite = false,
    this.isFavoriteLoading = false,
    this.onToggleFavorite,
    this.ad,
  });

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selectedLocation = location;
    final adWidget = ad;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: ListView(
            controller: scrollController,
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isLoading &&
                              selectedLocation != null &&
                              onToggleFavorite != null)
                            IconButton(
                              onPressed: isFavoriteLoading
                                  ? null
                                  : onToggleFavorite,
                              icon: Icon(
                                isFavorite
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                              ),
                              color: isFavorite ? colors.primary : null,
                              tooltip: isFavorite
                                  ? 'Remove from favorites'
                                  : 'Add to favorites',
                              visualDensity: VisualDensity.compact,
                            ),
                          IconButton(
                            onPressed: onClose,
                            icon: const Icon(Icons.close),
                            tooltip: 'Close',
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (isLoading)
                      const DelayedSkeleton(
                        child: AppSkeleton(
                          child: _LocationDetailsContent(
                            location: _skeletonLocation,
                            onStartNavigation: _ignoreStartNavigation,
                            onCall: _ignoreLocationAction,
                            onCopyEmail: _ignoreLocationAction,
                            onShare: _ignoreLocationAction,
                          ),
                        ),
                      )
                    else if (selectedLocation == null)
                      const Text('No location information available')
                    else
                      _LocationDetailsContent(
                        location: selectedLocation,
                        onStartNavigation: onStartNavigation,
                        onCall: onCall,
                        onCopyEmail: onCopyEmail,
                        onShare: onShare,
                      ),
                  ],
                ),
              ),

              if (adWidget != null && (isLoading || selectedLocation != null))
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: isLoading ? const BannerAdSkeleton() : adWidget,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationDetailsContent extends StatelessWidget {
  // Constants
  final PinnedLocation location;
  final ValueChanged<PinnedLocation> onStartNavigation;
  final ValueChanged<PinnedLocation>? onCall;
  final ValueChanged<PinnedLocation>? onCopyEmail;
  final ValueChanged<PinnedLocation>? onShare;

  const _LocationDetailsContent({
    required this.location,
    required this.onStartNavigation,
    this.onCall,
    this.onCopyEmail,
    this.onShare,
  });

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final email = location.email?.trim() ?? '';
    final phone = location.phone?.trim() ?? '';
    final hasLogo = location.logoUrl?.trim().isNotEmpty ?? false;
    final call = onCall;
    final copyEmail = onCopyEmail;
    final share = onShare;

    final titleAndAddress = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          location.name,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          location.address,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );

    final actionShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );

    final actions = <Widget>[
      FilledButton.icon(
        onPressed: () => onStartNavigation(location),
        icon: const Icon(Icons.navigation),
        label: const Text('Start navigation'),
        style: FilledButton.styleFrom(shape: actionShape),
      ),
      if (phone.isNotEmpty && call != null)
        OutlinedButton.icon(
          onPressed: () => call(location),
          icon: const Icon(Icons.call_outlined),
          label: const Text('Phone'),
          style: OutlinedButton.styleFrom(shape: actionShape),
        ),
      if (email.isNotEmpty && copyEmail != null)
        OutlinedButton.icon(
          onPressed: () => copyEmail(location),
          icon: const Icon(Icons.mail_outline),
          label: const Text('Copy email'),
          style: OutlinedButton.styleFrom(shape: actionShape),
        ),
      if (share != null)
        OutlinedButton.icon(
          onPressed: () => share(location),
          icon: const Icon(Icons.share_outlined),
          label: const Text('Share'),
          style: OutlinedButton.styleFrom(shape: actionShape),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (location.isCustomLocation && hasLogo)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 64,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: LocationLogo(
                    logoUrl: location.logoUrl,
                    size: 56,
                    borderRadius: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: titleAndAddress),
            ],
          )
        else
          titleAndAddress,

        if (email.isNotEmpty) ...[
          const SizedBox(height: 8),
          _CoordinateRow(label: 'Email', value: email),
        ],

        if (phone.isNotEmpty) ...[
          const SizedBox(height: 8),
          _CoordinateRow(label: 'Phone', value: phone),
        ],

        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 12),

        _CoordinateRow(
          label: 'Latitude',
          value: location.latitude.toStringAsFixed(6),
        ),

        const SizedBox(height: 12),

        _CoordinateRow(
          label: 'Longitude',
          value: location.longitude.toStringAsFixed(6),
        ),

        const SizedBox(height: 24),

        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: actions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) => actions[index],
          ),
        ),
      ],
    );
  }
}

class _CoordinateRow extends StatelessWidget {
  // Constants
  final String label;
  final String value;

  const _CoordinateRow({required this.label, required this.value});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        SelectableText(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
