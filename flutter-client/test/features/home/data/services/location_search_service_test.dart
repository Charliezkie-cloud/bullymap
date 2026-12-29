import 'dart:convert';

import 'package:bullymap/features/home/data/services/location_search_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(LocationSearchService.clearCache);

  tearDown(LocationSearchService.clearCache);

  const sampleRetrieveResponse = {
    'type': 'FeatureCollection',
    'features': [
      {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [123.8854, 10.3157],
        },
        'properties': {
          'name': 'Sample Cafe',
          'mapbox_id': 'mbx_cafe_123',
          'address': '123 Mango Ave, Cebu City',
        },
      },
    ],
  };

  test('retrieve fetches a place once and caches it', () async {
    var getCallCount = 0;
    Uri? capturedUri;

    final mockClient = MockClient((request) async {
      getCallCount++;
      capturedUri = request.url;
      return http.Response(jsonEncode(sampleRetrieveResponse), 200);
    });

    await http.runWithClient(() async {
      final first = await LocationSearchService.retrieve('mbx_cafe_123');

      expect(first.name, 'Sample Cafe');
      expect(first.address, '123 Mango Ave, Cebu City');
      expect(first.latitude, 10.3157);
      expect(first.longitude, 123.8854);
      expect(first.mapboxId, 'mbx_cafe_123');
      expect(getCallCount, 1);
      expect(capturedUri?.path, '/search/searchbox/v1/retrieve/mbx_cafe_123');

      final second = await LocationSearchService.retrieve('mbx_cafe_123');

      expect(second.name, 'Sample Cafe');
      expect(getCallCount, 1);
      expect(LocationSearchService.getCachedPlace('mbx_cafe_123'), isNotNull);
    }, () => mockClient);
  });
}
