import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fromJson reads the reverse-geocoded Mapbox id', () {
    final location = PinnedLocation.fromJson(
      const {
        'name_preferred': 'Mango Eatery',
        'full_address': '123 Mango Avenue',
        'mapbox_id': '  mbx_cafe_123  ',
      },
      10.3157,
      123.8854,
    );

    expect(location.mapboxId, 'mbx_cafe_123');
  });

  test(
    'fromJson treats a missing, blank, or non-string Mapbox id as absent',
    () {
      final missing = PinnedLocation.fromJson(
        const {'name': 'Dropped pin'},
        10.3157,
        123.8854,
      );
      final blank = PinnedLocation.fromJson(
        const {'name': 'Dropped pin', 'mapbox_id': '  '},
        10.3157,
        123.8854,
      );
      final invalid = PinnedLocation.fromJson(
        const {'name': 'Dropped pin', 'mapbox_id': 123},
        10.3157,
        123.8854,
      );

      expect(missing.mapboxId, isNull);
      expect(blank.mapboxId, isNull);
      expect(invalid.mapboxId, isNull);
    },
  );

  test('fromMapboxFeature preserves the feature Mapbox id', () {
    final location = PinnedLocation.fromMapboxFeature(const {
      'type': 'Feature',
      'geometry': {
        'type': 'Point',
        'coordinates': [123.8854, 10.3157],
      },
      'properties': {
        'name': 'Mango Eatery',
        'full_address': '123 Mango Avenue',
        'mapbox_id': 'mbx_cafe_123',
      },
    });

    expect(location.name, 'Mango Eatery');
    expect(location.address, '123 Mango Avenue');
    expect(location.mapboxId, 'mbx_cafe_123');
  });
}
