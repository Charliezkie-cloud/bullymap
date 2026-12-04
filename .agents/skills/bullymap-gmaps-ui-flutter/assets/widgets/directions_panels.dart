import 'package:flutter/material.dart';

import 'map_state.dart';
import 'map_tokens.dart';

/// Top card for directions preview: origin, destination, swap, travel modes.
class RoutePreviewHeader extends StatelessWidget {
  const RoutePreviewHeader({
    super.key,
    required this.originLabel,
    required this.destinationLabel,
    required this.travelMode,
    required this.onTravelModeChanged,
    required this.onBack,
    this.onSwap,
  });

  final String originLabel;
  final String destinationLabel;
  final TravelMode travelMode;
  final ValueChanged<TravelMode> onTravelModeChanged;
  final VoidCallback onBack;
  final VoidCallback? onSwap;

  static const _modes = [
    (TravelMode.drive, Icons.directions_car, 'Drive'),
    (TravelMode.transit, Icons.directions_transit, 'Transit'),
    (TravelMode.walk, Icons.directions_walk, 'Walk'),
    (TravelMode.bike, Icons.directions_bike, 'Bike'),
  ];

  @override
  Widget build(BuildContext context) {
    final muted = mapIconColor(context);
    return Material(
      color: mapSurface(context),
      elevation: 3,
      borderRadius: BorderRadius.circular(MapTokens.sheetRadius),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 8, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  icon: Icon(Icons.arrow_back, color: muted),
                  onPressed: onBack,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Stop(icon: Icons.circle_outlined, text: originLabel),
                      const Divider(height: 1),
                      _Stop(icon: Icons.place, text: destinationLabel, color: Colors.red),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Swap start and destination',
                  icon: Icon(Icons.swap_vert, color: muted),
                  onPressed: onSwap,
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final (mode, icon, label) in _modes)
                  _ModeTab(
                    icon: icon,
                    label: label,
                    selected: mode == travelMode,
                    onTap: () => onTravelModeChanged(mode),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color ?? mapIconColor(context)),
            const SizedBox(width: 12),
            Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ),
      );
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? MapTokens.blue : mapIconColor(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? MapTokens.blue : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Icon(icon, color: color),
        ),
      ),
    );
  }
}

/// Bottom card for directions preview: ETA, distance, Start button.
class RouteSummaryCard extends StatelessWidget {
  const RouteSummaryCard({
    super.key,
    required this.duration,
    required this.distance,
    required this.onStart,
  });

  final String duration; // e.g. "18 min"
  final String distance; // e.g. "6.2 km"
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: mapSurface(context),
      elevation: 6,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(MapTokens.sheetRadius),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    duration,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(color: MapTokens.etaGreen),
                  ),
                  Text(distance,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: mapIconColor(context))),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.navigation),
              label: const Text('Start'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Green maneuver banner shown at the top during navigation.
class NavigationBanner extends StatelessWidget {
  const NavigationBanner({
    super.key,
    required this.maneuverIcon,
    required this.distance,
    required this.instruction,
  });

  final IconData maneuverIcon;
  final String distance; // e.g. "300 m"
  final String instruction; // e.g. "Turn left onto Osmeña Blvd"

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Material(
        color: MapTokens.navGreen,
        elevation: 4,
        borderRadius: BorderRadius.circular(MapTokens.sheetRadius),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(maneuverIcon, size: 48, color: Colors.white),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      distance,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      instruction,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom bar during navigation: minutes left, distance, arrival time, exit.
class NavigationEtaBar extends StatelessWidget {
  const NavigationEtaBar({
    super.key,
    required this.minutesLeft,
    required this.distanceLeft,
    required this.arrival,
    required this.onExit,
  });

  final String minutesLeft; // "12 min"
  final String distanceLeft; // "4.1 km"
  final String arrival; // "8:42 PM"
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: mapSurface(context),
      elevation: 6,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(MapTokens.sheetRadius),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 12, 8, 12 + MediaQuery.paddingOf(context).bottom),
        child: Row(
          children: [
            const SizedBox(width: 40), // balances the exit button
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    minutesLeft,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(color: MapTokens.etaGreen),
                  ),
                  Text(
                    '$distanceLeft · $arrival',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: mapIconColor(context)),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Exit navigation',
              icon: const Icon(Icons.close),
              onPressed: onExit,
            ),
          ],
        ),
      ),
    );
  }
}
