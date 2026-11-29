import 'package:flutter/material.dart';

class MapCategory {
  final String label;
  final IconData icon;
  final String query;

  const MapCategory({
    required this.label,
    required this.icon,
    required this.query,
  });
}

class MapCategoryChips extends StatelessWidget {
  static const List<MapCategory> defaultCategories = [
    MapCategory(
      label: 'Restaurants',
      icon: Icons.restaurant,
      query: 'restaurant',
    ),
    MapCategory(
      label: 'Gas Stations',
      icon: Icons.local_gas_station,
      query: 'gas station',
    ),
    MapCategory(label: 'Hotels', icon: Icons.hotel, query: 'hotel'),
    MapCategory(label: 'Parking', icon: Icons.local_parking, query: 'parking'),
    MapCategory(label: 'School', icon: Icons.school, query: 'school'),
    MapCategory(label: 'Bar', icon: Icons.local_bar, query: 'bar'),
    MapCategory(label: 'Salon', icon: Icons.content_cut, query: 'salon'),
    MapCategory(label: 'Market', icon: Icons.storefront, query: 'market'),
    MapCategory(label: 'Mall', icon: Icons.local_mall, query: 'shopping mall'),
    MapCategory(label: 'Store', icon: Icons.shopping_bag, query: 'store'),
  ];

  final ValueChanged<MapCategory> onCategorySelected;
  final VoidCallback? onCategoryUnselected;
  final String? selectedCategory;
  final List<MapCategory> categories;

  const MapCategoryChips({
    super.key,
    required this.onCategorySelected,
    this.onCategoryUnselected,
    this.selectedCategory,
    this.categories = defaultCategories,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SizedBox(
      height: 38,
      child: ListView.separated(
        clipBehavior: Clip.none,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selectedCategory == category.label;

          return Material(
            elevation: 2,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            color: isSelected
                ? colorScheme.primaryContainer
                : colorScheme.surface,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                if (isSelected) {
                  onCategoryUnselected?.call();
                } else {
                  onCategorySelected(category);
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      category.icon,
                      size: 16,
                      color: isSelected
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      category.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isSelected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
