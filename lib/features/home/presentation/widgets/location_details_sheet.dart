import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/widgets/skeleton_views.dart';
import 'package:flutter/material.dart';

const _skeletonLocation = PinnedLocation(
  name: 'Skeleton Place',
  address: '123 Skeleton Street, Skeleton City',
  latitude: 10.3157,
  longitude: 123.8854,
);

void _ignoreStartNavigation(PinnedLocation location) {}

class LocationDetailsSheet extends StatelessWidget {
  // Constants
  final PinnedLocation? location;
  final ValueChanged<PinnedLocation> onStartNavigation;
  final VoidCallback onClose;
  final ScrollController scrollController;
  final bool isLoading;

  const LocationDetailsSheet({
    super.key,
    required this.location,
    required this.isLoading,
    required this.onClose,
    required this.onStartNavigation,
    required this.scrollController,
  });

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selectedLocation = location;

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
            padding: const EdgeInsets.symmetric(horizontal: 12),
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

              const SizedBox(height: 12),

              if (isLoading)
                const DelayedSkeleton(
                  child: AppSkeleton(
                    child: _LocationDetailsContent(
                      location: _skeletonLocation,
                      onStartNavigation: _ignoreStartNavigation,
                    ),
                  ),
                )
              else if (selectedLocation == null)
                const Text('No location information available')
              else
                _LocationDetailsContent(
                  location: selectedLocation,
                  onStartNavigation: onStartNavigation,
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

  const _LocationDetailsContent({
    required this.location,
    required this.onStartNavigation,
  });

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final phone = location.phone;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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

        if (phone != null && phone.trim().isNotEmpty) ...[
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
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => onStartNavigation(location),
            icon: const Icon(Icons.navigation),
            label: const Text('Start navigation'),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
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
