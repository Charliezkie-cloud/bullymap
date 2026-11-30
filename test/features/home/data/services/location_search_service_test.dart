import 'dart:convert';

import 'package:bullymap/features/home/data/services/location_search_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() {
    LocationSearchService.clearCache();
  });

  tearDown(() {
    LocationSearchService.clearCache();
  });

  const sampleCategoryResponse = {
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
          'place_formatted': 'Cebu City, Philippines',
          'full_address': '123 Mango Ave, Cebu City',
        },
      },
      {
        'type': 'Feature',
        'geometry': {
          'type': 'Point',
          'coordinates': [123.8900, 10.3200],
        },
        'properties': {
          'name': 'Sample Bakery',
          'mapbox_id': 'mbx_bakery_456',
          'place_formatted': 'Cebu City, Philippines',
        },
      },
    ],
  };

  test(
    'fetchCategoryPlaces makes 1 GET request to canonical category endpoint',
    () async {
      var getCallCount = 0;
      Uri? capturedUri;

      final mockClient = MockClient((request) async {
        if (request.method == 'GET') {
          getCallCount++;
          capturedUri = request.url;
          return http.Response(jsonEncode(sampleCategoryResponse), 200);
        }
        return http.Response('Not Found', 404);
      });

      final result = await LocationSearchService.fetchCategoryPlaces(
        'Gas Stations',
        latitude: 10.3157,
        longitude: 123.8854,
        limit: 6,
        client: mockClient,
      );

      // Exactly 1 HTTP GET request
      expect(getCallCount, 1);
      expect(capturedUri?.path, '/search/searchbox/v1/category/gas_station');
      expect(capturedUri?.queryParameters['limit'], '6');
      expect(capturedUri?.queryParameters['proximity'], '123.8854,10.3157');

      // Places parsed with coordinates
      expect(result.places.length, 2);
      expect(result.places.first.name, 'Sample Cafe');
      expect(result.places.first.longitude, 123.8854);
      expect(result.places.first.latitude, 10.3157);

      // Suggestions parsed
      expect(result.suggestions.length, 2);
      expect(result.suggestions.first.mapboxId, 'mbx_cafe_123');
      expect(result.suggestions.first.name, 'Sample Cafe');

      // Place cache is pre-populated
      expect(LocationSearchService.getCachedPlace('mbx_cafe_123'), isNotNull);
    },
  );

  test('fetchCategoryPlaces falls back to forward endpoint for non-canonical queries', () async {
    var getCallCount = 0;
    Uri? capturedUri;

    final mockClient = MockClient((request) async {
      if (request.method == 'GET') {
        getCallCount++;
        capturedUri = request.url;
        return http.Response(jsonEncode(sampleCategoryResponse), 200);
      }
      return http.Response('Not Found', 404);
    });

    final result = await LocationSearchService.fetchCategoryPlaces(
      'art gallery',
      latitude: 10.3157,
      longitude: 123.8854,
      client: mockClient,
    );

    expect(getCallCount, 1);
    expect(capturedUri?.path, '/search/searchbox/v1/forward');
    expect(capturedUri?.queryParameters['q'], 'art gallery');
    expect(result.places.length, 2);
  });

  test(
    'retrieve returns cached location without making any HTTP request',
    () async {
      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode(sampleCategoryResponse), 200);
      });

      await LocationSearchService.fetchCategoryPlaces(
        'restaurant',
        latitude: 10.3157,
        longitude: 123.8854,
        client: mockClient,
      );

      // Now call retrieve for mbx_cafe_123 - since it is cached, retrieve completes with 0 GETs
      final retrieved = await LocationSearchService.retrieve('mbx_cafe_123');
      expect(retrieved.name, 'Sample Cafe');
      expect(retrieved.latitude, 10.3157);
      expect(retrieved.longitude, 123.8854);
    },
  );
}
