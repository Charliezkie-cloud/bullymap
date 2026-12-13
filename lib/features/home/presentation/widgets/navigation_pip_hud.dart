import 'package:bullymap/features/home/controllers/navigation_controller.dart';
import 'package:bullymap/features/home/data/models/navigation_step.dart';
import 'package:material_ui/material_ui.dart';

class NavigationPipHud extends StatelessWidget {
  const NavigationPipHud({super.key});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SafeArea(
        // The overlay sits at the bottom so the road ahead stays visible.
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [_PipTurnCard()],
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
