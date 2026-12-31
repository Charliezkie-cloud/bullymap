import 'dart:convert';

import 'package:bullymap/features/home/data/services/geocode_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('reverse geocoding preserves the Mapbox feature id', () async {
    Uri? capturedUri;
    final client = MockClient((request) async {
      capturedUri = request.url;
      return http.Response(
        jsonEncode({
          'type': 'FeatureCollection',
          'features': [
            {
              'type': 'Feature',
              'geometry': {
                'type': 'Point',
                'coordinates': [123.8854, 10.3157],
              },
              'properties': {
                'mapbox_id': 'mbx_cafe_123',
                'name_preferred': 'Mango Eatery',
                'full_address': '123 Mango Avenue',
              },
            },
          ],
        }),
        200,
      );
    });

    await http.runWithClient(() async {
      final location = await GeocodeService.reverseGeocode(
        latitude: 10.3157,
        longitude: 123.8854,
      );

      expect(location?.name, 'Mango Eatery');
      expect(location?.address, '123 Mango Avenue');
      expect(location?.mapboxId, 'mbx_cafe_123');
      expect(capturedUri?.path, '/search/geocode/v6/reverse');
    }, () => client);
  });

  test('reverse geocoding without a Mapbox id keeps the pin local', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'type': 'FeatureCollection',
          'features': [
            {
              'type': 'Feature',
              'geometry': {
                'type': 'Point',
                'coordinates': [123.8854, 10.3157],
              },
              'properties': {
                'name_preferred': 'Some Street',
                'full_address': 'Some Street, Cebu City',
              },
            },
          ],
        }),
        200,
      );
    });

    await http.runWithClient(() async {
      final location = await GeocodeService.reverseGeocode(
        latitude: 10.3157,
        longitude: 123.8854,
      );

      expect(location?.name, 'Some Street');
      expect(location?.mapboxId, isNull);
    }, () => client);
  });
}
