import 'package:flutter/material.dart';

import 'map_state.dart';
import 'map_tokens.dart';

/// 40x40 circular map button (layers, my-location, mute, etc.).
class MapRoundButton extends StatelessWidget {
  const MapRoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: mapSurface(context),
      elevation: 2,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: MapTokens.roundButton,
            height: MapTokens.roundButton,
            child: Icon(icon, size: 24, color: iconColor ?? mapIconColor(context)),
          ),
        ),
      ),
    );
  }
}

class LayersButton extends StatelessWidget {
  const LayersButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => MapRoundButton(
        icon: Icons.layers_outlined,
        tooltip: 'Map layers',
        onPressed: onPressed,
      );
}

/// Idle: grey crosshair. Located: blue crosshair. Following: blue arrow.
class MyLocationButton extends StatelessWidget {
  const MyLocationButton({super.key, required this.state, required this.onPressed});
  final LocationButtonState state;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (state) {
      LocationButtonState.idle => (Icons.my_location_outlined, null, 'Show my location'),
      LocationButtonState.located => (Icons.my_location, MapTokens.blue, 'Follow my location'),
      LocationButtonState.following => (Icons.navigation, MapTokens.blue, 'Stop following'),
    };
    return MapRoundButton(
      icon: icon,
      iconColor: color,
      tooltip: label,
      onPressed: onPressed,
    );
  }
}
