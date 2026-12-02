import 'package:bullymap/features/home/controllers/navigation_controller.dart';
import 'package:bullymap/features/home/data/models/navigation_route.dart';
import 'package:bullymap/features/home/data/models/navigation_step.dart';
import 'package:flutter/material.dart';

class NavigationPipHud extends StatelessWidget {
  const NavigationPipHud({super.key});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SafeArea(
        // The overlay stays at the top so the Mapbox logo and attribution
        // at the bottom of the map remain visible.
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [
                _PipTurnCard(),
                SizedBox(height: 4),
                _PipEtaPill(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PipTurnCard extends StatelessWidget {
  const _PipTurnCard();

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: NavigationController.hasArrived,
      builder: (context, hasArrived, _) {
        if (hasArrived) return const _PipCard(child: _PipArrivedContent());

        return ValueListenableBuilder<NavigationStep?>(
          valueListenable: NavigationController.currentStep,
          builder: (context, step, _) {
            if (step == null) return const SizedBox.shrink();

            return _PipCard(
              child: Row(
                children: [
                  Icon(step.maneuverIcon, color: Colors.white, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          step.formattedDistance,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          step.instruction,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PipEtaPill extends StatelessWidget {
  const _PipEtaPill();

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: NavigationController.hasArrived,
      builder: (context, hasArrived, _) {
        if (hasArrived) return const SizedBox.shrink();

        return ValueListenableBuilder<NavigationRoute?>(
          valueListenable: NavigationController.activeRoute,
          builder: (context, route, _) {
            return ValueListenableBuilder<double>(
              valueListenable: NavigationController.remainingDistance,
              builder: (context, remainingDistance, _) {
                final distance = remainingDistance > 0
                    ? remainingDistance
                    : (route?.distance ?? 0.0);
                if (route == null || route.distance <= 0 || distance <= 0) {
                  return const SizedBox.shrink();
                }

                final duration = (distance / route.distance) * route.duration;

                return Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(12),
                  color: Theme.of(context).colorScheme.surface,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Text(
                      '${_formatDuration(duration)} • ${_formatDistance(distance)}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _PipCard extends StatelessWidget {
  // Constants
  final Widget child;

  const _PipCard({required this.child});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(12),
      color: const Color(0xFF15803D),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: child,
      ),
    );
  }
}

class _PipArrivedContent extends StatelessWidget {
  const _PipArrivedContent();

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Icon(Icons.check_circle_rounded, color: Colors.white, size: 24),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Arrived!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

String _formatDistance(double meters) {
  if (meters >= 1000) {
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }
  return '${meters.round()} m';
}

String _formatDuration(double seconds) {
  final minutes = (seconds / 60).round();
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final remainingMinutes = minutes % 60;
  return '${hours}h ${remainingMinutes}m';
}
