import 'package:flutter/material.dart';

import 'map_tokens.dart';

class MapCategory {
  const MapCategory(this.id, this.label, this.icon);
  final String id;
  final String label;
  final IconData icon;
}

const defaultMapCategories = [
  MapCategory('restaurants', 'Restaurants', Icons.restaurant),
  MapCategory('coffee', 'Coffee', Icons.local_cafe),
  MapCategory('gas', 'Gas', Icons.local_gas_station),
  MapCategory('hotels', 'Hotels', Icons.hotel),
  MapCategory('groceries', 'Groceries', Icons.local_grocery_store),
  MapCategory('atm', 'ATMs', Icons.atm),
];

/// Horizontally scrolling chips under the search bar.
class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.selectedId,
    required this.onSelected,
    this.categories = defaultMapCategories,
  });

  final String? selectedId;
  final ValueChanged<String> onSelected;
  final List<MapCategory> categories;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MapTokens.chipHeight + 4, // room for shadow
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: MapTokens.edge),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: MapTokens.chipGap),
        itemBuilder: (context, i) {
          final c = categories[i];
          return _Chip(
            category: c,
            selected: c.id == selectedId,
            onTap: () => onSelected(c.id),
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final MapCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = selected
        ? (dark ? MapTokens.routeBlueDark : MapTokens.blue)
        : mapIconColor(context);
    final bg = selected
        ? (dark ? MapTokens.darkElevated : MapTokens.blueTint)
        : mapSurface(context);

    return Semantics(
      button: true,
      selected: selected,
      label: category.label,
      child: Material(
        color: bg,
        elevation: 2,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(category.icon, size: 18, color: fg),
                const SizedBox(width: 6),
                Text(
                  category.label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: selected ? fg : null,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
