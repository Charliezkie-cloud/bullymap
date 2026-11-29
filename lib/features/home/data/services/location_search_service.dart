
import 'dart:convert';
import 'package:bullymap/core/config/env.dart';
import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

class LocationSearchService {
  // Constants
  static final Map<String, PinnedLocation> _placeCache = {};

  // States
  static String _sessionToken = const Uuid().v4();

  // Methods
  static Future<List<Map<String, dynamic>>> suggestLocations(String query, { required double latitude, required double longitude }) async {
    if (query.trim().isEmpty) return [];

    final uri = Uri.https(
      'api.mapbox.com',
      '/search/searchbox/v1/suggest',
      {
        'q': query,
        'access_token': Env.mapBoxAccessToken,
        'session_token': _sessionToken,
        'limit': '5',
        'language': 'en',
        'proximity': '$longitude,$latitude',
      },
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to search locations');
    }

    final data = jsonDecode(response.body);

    return List<Map<String, dynamic>>.from(
      data['suggestions'],
    ).where((item) => item['feature_type'] != 'category').toList();
  }
  
  static Future<List<Map<String, dynamic>>> searchLocations(String query, { required double latitude, required double longitude }) async {
    if (query.trim().isEmpty) return [];

    final uri = Uri.https(
      'api.mapbox.com',
      '/search/searchbox/v1/suggest',
      {
        'q': query,
        'access_token': Env.mapBoxAccessToken,
        'session_token': _sessionToken,
        'limit': '10',
        'language': 'en',
        'proximity': '$longitude,$latitude',
      },
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to search locations');
    }

    final data = jsonDecode(response.body);

    return List<Map<String, dynamic>>.from(
      data['suggestions'],
    ).where((item) => item['feature_type'] != 'category').toList();
  }

  static Future<Map<String, dynamic>> retrieveLocation(String mapboxId) async {
    final uri = Uri.https(
      'api.mapbox.com',
      '/search/searchbox/v1/retrieve/$mapboxId',
      {
        'access_token': Env.mapBoxAccessToken,
        'session_token': _sessionToken,
      },
    );

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to retrieve location');
    }

    final data = jsonDecode(response.body);

    return data['features'][0];
  }

  static Future<PinnedLocation> retrieve(String mapboxId) async {
    final cached = _placeCache[mapboxId];
    if (cached != null) return cached;

    final uri = Uri.https(
      'api.mapbox.com',
      '/search/searchbox/v1/retrieve/$mapboxId',
      {'session_token': _sessionToken, 'access_token': Env.mapBoxAccessToken},
    );

    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Retrieve failed: ${res.statusCode}');
    }

    final feature = (jsonDecode(res.body)['features'] as List).first;
    final coords = feature['geometry']['coordinates'] as List;
    final props = feature['properties'] as Map<String, dynamic>;

    final location = PinnedLocation(
      name: props['name'] as String? ?? '',
      address: props['address'] as String? ?? '',
      longitude: (coords[0] as num).toDouble(),
      latitude: (coords[1] as num).toDouble(),
    );

    _placeCache[mapboxId] = location;
    startSession();
    return location;
  }

  // Mapbox bills one suggest plus its retrieve as a single session, so each
  // new search starts a new session token.
  static void startSession() {
    _sessionToken = const Uuid().v4();
  }
}
