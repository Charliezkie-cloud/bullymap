import 'package:flutter/material.dart';

import 'map_state.dart';
import 'map_tokens.dart';

/// Draggable place-details sheet with three snap points.
///
/// Place it inside `Positioned.fill` in the screen's Stack so the transparent
/// area above the sheet lets touches reach the map.
/// Listen for extent changes with a `NotificationListener<DraggableScrollableNotification>`
/// wrapped around this widget (see map_screen.dart).
class PlaceBottomSheet extends StatelessWidget {
  const PlaceBottomSheet({
    super.key,
    required this.place,
    required this.onDirections,
    required this.onStart,
    this.onSave,
    this.onShare,
    this.controller,
  });

  final Place place;
  final VoidCallback onDirections;
  final VoidCallback onStart;
  final VoidCallback? onSave;
  final VoidCallback? onShare;
  final DraggableScrollableController? controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = mapIconColor(context);

    return DraggableScrollableSheet(
      controller: controller,
      initialChildSize: MapTokens.sheetPeek,
      minChildSize: MapTokens.sheetPeek,
      maxChildSize: MapTokens.sheetFull,
      snap: true,
      snapSizes: const [MapTokens.sheetPeek, MapTokens.sheetHalf, MapTokens.sheetFull],
      builder: (context, scrollController) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: mapSurface(context),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(MapTokens.sheetRadius),
            ),
            boxShadow: const [
              BoxShadow(blurRadius: 8, color: Colors.black26, offset: Offset(0, -1)),
            ],
          ),
          child: ListView(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(
              16, 8, 16, 16 + MediaQuery.paddingOf(context).bottom),
            children: [
              const _Grabber(),
              const SizedBox(height: 12),
              Text(place.name, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                [
                  if (place.rating != null) '${place.rating!.toStringAsFixed(1)} ★',
                  if (place.category != null) place.category!,
                ].join(' · '),
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilledButton.icon(
                      onPressed: onDirections,
                      icon: const Icon(Icons.directions, size: 18),
                      label: const Text('Directions'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: onStart,
                      icon: const Icon(Icons.navigation_outlined, size: 18),
                      label: const Text('Start'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: onSave,
                      icon: const Icon(Icons.bookmark_border, size: 18),
                      label: const Text('Save'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: onShare,
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text('Share'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 32),
              if (place.address != null)
                _InfoRow(icon: Icons.place_outlined, text: place.address!),
              // Add hours, phone, website, photos, reviews rows here.
            ],
          ),
        );
      },
    );
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();
  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 32,
          height: 4,
          decoration: BoxDecoration(
            color: MapTokens.grabber,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: MapTokens.blue),
            const SizedBox(width: 16),
            Expanded(child: Text(text)),
          ],
        ),
      );
}
