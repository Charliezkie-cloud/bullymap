import 'package:flutter/material.dart';

import 'map_tokens.dart';

/// Floating search bar. Tapping should push a full-screen search route,
/// not turn this into an inline text field over the map.
class MapSearchBar extends StatelessWidget {
  const MapSearchBar({
    super.key,
    required this.onTap,
    this.hint = 'Search here',
    this.onLeadingTap,
    this.leadingIcon = Icons.menu,
    this.trailing,
  });

  final VoidCallback onTap;
  final String hint;
  final VoidCallback? onLeadingTap;
  final IconData leadingIcon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final iconColor = mapIconColor(context);
    return Material(
      color: mapSurface(context),
      elevation: 3,
      shadowColor: Colors.black54,
      borderRadius: BorderRadius.circular(MapTokens.searchBarRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(MapTokens.searchBarRadius),
        onTap: onTap,
        child: SizedBox(
          height: MapTokens.searchBarHeight,
          child: Row(
            children: [
              IconButton(
                tooltip: leadingIcon == Icons.arrow_back ? 'Back' : 'Menu',
                icon: Icon(leadingIcon, color: iconColor),
                onPressed: onLeadingTap,
              ),
              Expanded(
                child: Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: iconColor),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: trailing ??
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: MapTokens.blueTint,
                      child: Icon(Icons.person, size: 20, color: MapTokens.blue),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
