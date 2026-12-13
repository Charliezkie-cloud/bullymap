import 'dart:math' as math;

import 'package:bullymap/features/home/presentation/widgets/map_fab.dart';
import 'package:material_ui/material_ui.dart';

class MapActionButtons extends StatefulWidget {
  final VoidCallback onCompassPressed;
  final VoidCallback onRecenterPressed;

  final double mapBearing;
  final bool showCompass;
  final bool isLoadingLocation;

  const MapActionButtons({
    super.key,

    required this.onCompassPressed,
    required this.onRecenterPressed,

    required this.mapBearing,
    required this.showCompass,
    this.isLoadingLocation = false,
  });

  @override
  State<MapActionButtons> createState() => _MapActionButtonsState();
}

class _MapActionButtonsState extends State<MapActionButtons>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  // Whether the compass FAB accepts taps (blocked while fading out).
  bool _compassEnabled = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    if (widget.showCompass) {
      _compassEnabled = true;
      _fadeController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(MapActionButtons oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showCompass && !oldWidget.showCompass) {
      _compassEnabled = true;
      _fadeController.forward();
    } else if (!widget.showCompass && oldWidget.showCompass) {
      _fadeOut();
    }
  }

  void _fadeOut() {
    _compassEnabled = false;
    _fadeController.reverse();
  }

  Future<void> _onCompassPressed() async {
    _compassEnabled = false;
    widget.onCompassPressed();
    // Let the map animate to north, then fade out.
    await Future.delayed(const Duration(milliseconds: 520));
    if (mounted) _fadeController.reverse();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        FadeTransition(
          opacity: _fadeAnimation,
          child: IgnorePointer(
            ignoring: !_compassEnabled,
            child: MapFab(
              tooltip: 'Reset north',
              onPressed: _onCompassPressed,
              child: Transform.rotate(
                angle: -widget.mapBearing * math.pi / 180,
                child: const Icon(Icons.navigation, color: Colors.red),
              ),
            ),
          ),
        ),

        MapFab(
          tooltip: 'Recenter',
          onPressed: !widget.isLoadingLocation ? widget.onRecenterPressed : null,
          child: !widget.isLoadingLocation
              ? const Icon(Icons.my_location)
              : const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
        ),
      ],
    );
  }
}
