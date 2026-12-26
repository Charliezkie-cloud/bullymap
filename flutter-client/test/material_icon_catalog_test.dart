import 'package:bullymap/features/home/presentation/widgets/map_category_chips.dart';
import 'package:bullymap/material_icon_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('MaterialIconCatalog', () {
    test('contains every solid Material icon', () {
      expect(MaterialIconCatalog.byKey, hasLength(2231));
    });

    test('uses backend-compatible keys with no style variants', () {
      final pattern = RegExp(r'^[a-z0-9_]+$');

      for (final key in MaterialIconCatalog.byKey.keys) {
        expect(pattern.hasMatch(key), isTrue, reason: key);
        expect(key.length, lessThanOrEqualTo(50), reason: key);
        expect(
          key.endsWith('_rounded') ||
              key.endsWith('_outlined') ||
              key.endsWith('_sharp') ||
              key.endsWith('_two_tone'),
          isFalse,
          reason: key,
        );
      }
    });

    test('resolves each key to its own icon', () {
      for (final entry in MaterialIconCatalog.byKey.entries) {
        expect(
          MaterialIconCatalog.resolve(entry.key),
          entry.value,
          reason: entry.key,
        );
      }
    });

    test('falls back for null, empty, and unknown keys', () {
      expect(MaterialIconCatalog.resolve(null), Icons.category);
      expect(MaterialIconCatalog.resolve(''), Icons.category);
      expect(MaterialIconCatalog.resolve('not_a_material_icon'), Icons.category);
    });

    test('default categories keep their existing icons', () {
      const expected = <String, ({String key, IconData icon})>{
        'Restaurants': (key: 'restaurant', icon: Icons.restaurant),
        'Gas Stations': (
          key: 'local_gas_station',
          icon: Icons.local_gas_station,
        ),
        'Hotels': (key: 'hotel', icon: Icons.hotel),
        'Parking': (key: 'local_parking', icon: Icons.local_parking),
        'School': (key: 'school', icon: Icons.school),
        'Bar': (key: 'local_bar', icon: Icons.local_bar),
        'Salon': (key: 'content_cut', icon: Icons.content_cut),
        'Market': (key: 'storefront', icon: Icons.storefront),
        'Mall': (key: 'local_mall', icon: Icons.local_mall),
        'Store': (key: 'shopping_bag', icon: Icons.shopping_bag),
      };

      expect(
        MapCategoryChips.defaultCategories,
        hasLength(expected.length),
      );

      for (final category in MapCategoryChips.defaultCategories) {
        final expectedCategory = expected[category.label];
        expect(expectedCategory, isNotNull, reason: category.label);
        expect(category.iconKey, expectedCategory!.key);
        expect(category.icon, expectedCategory.icon);
      }
    });
  });
}
