import 'dart:convert';

import 'package:bullymap/core/config/env.dart';
import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/data/services/search_session.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class LocationSearchService {
  // Constants
  static const _maxQueryLength = 256;
  static final Map<String, PinnedLocation> _placeCache = {};

  // States
  static final SearchSession _session = SearchSession();

  // Methods
  static Future<List<Map<String, dynamic>>> suggestLocations(
    String query, {
    required double latitude,
    required double longitude,
  }) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty || trimmedQuery.length > _maxQueryLength)
      return [];

    final uri = Uri.https('api.mapbox.com', '/search/searchbox/v1/suggest', {
      'q': trimmedQuery,
      'access_token': Env.mapBoxAccessToken,
      'session_token': _session.tokenForSuggest(),
      'limit': '5',
      'language': 'en',
      'proximity': '$longitude,$latitude',
    });

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to search locations');
    }

    final data = jsonDecode(response.body);

    return List<Map<String, dynamic>>.from(data['suggestions'])
        .where((item) => item['feature_type'] != 'category')
        .toList();
  }

  static Future<List<Map<String, dynamic>>> searchLocations(
    String query, {
    required double latitude,
    required double longitude,
  }) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty || trimmedQuery.length > _maxQueryLength)
      return [];

    final uri = Uri.https('api.mapbox.com', '/search/searchbox/v1/suggest', {
      'q': trimmedQuery,
      'access_token': Env.mapBoxAccessToken,
      'session_token': _session.tokenForSuggest(),
      'limit': '10',
      'language': 'en',
      'proximity': '$longitude,$latitude',
    });

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to search locations');
    }

    final data = jsonDecode(response.body);

    return List<Map<String, dynamic>>.from(data['suggestions'])
        .where((item) => item['feature_type'] != 'category')
        .toList();
  }

  static Future<Map<String, dynamic>> retrieveLocation(String mapboxId) async {
    final uri = Uri.https(
      'api.mapbox.com',
      '/search/searchbox/v1/retrieve/$mapboxId',
      {'access_token': Env.mapBoxAccessToken, 'session_token': _session.token},
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to retrieve location');
    }

    _session.markRetrieved();

    final data = jsonDecode(response.body);

    return data['features'][0];
  }

  static Future<PinnedLocation> retrieve(String mapboxId) async {
    final cached = _placeCache[mapboxId];
    if (cached != null) return cached;

    final uri = Uri.https(
      'api.mapbox.com',
      '/search/searchbox/v1/retrieve/$mapboxId',
      {'session_token': _session.token, 'access_token': Env.mapBoxAccessToken},
    );

    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Retrieve failed: ${res.statusCode}');
    }

    _session.markRetrieved();

    final feature = (jsonDecode(res.body)['features'] as List).first;
    final coords = feature['geometry']['coordinates'] as List;
    final props = feature['properties'] as Map<String, dynamic>;

    final location = PinnedLocation(
      name: props['name'] as String? ?? 'Selected place',
      address: props['address'] as String? ?? '',
      longitude: (coords[0] as num).toDouble(),
      latitude: (coords[1] as num).toDouble(),
      mapboxId: mapboxId,
    );

    _placeCache[mapboxId] = location;
    return location;
  }

  @visibleForTesting
  static PinnedLocation? getCachedPlace(String mapboxId) =>
      _placeCache[mapboxId];

  @visibleForTesting
  static void clearCache() => _placeCache.clear();

  // Callers invoke this on search focus. Only a completed or idle session is
  // replaced: rotating an active one would split a single search into several
  // billable sessions.
  static void startSession() => _session.startIfStale();
}
