import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/data/models/user_place_sync_target.dart';
import 'package:bullymap/data/services/user_places_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_client_adapter.dart';

Map<String, Object?> favoriteResponse({String? ownerUserId}) {
  return {
    'userPublicId': 'server-user',
    'placePublicId': null,
    'mapboxId': 'mapbox-1',
    'createdAt': '2026-12-01T00:00:00Z',
    'updatedAt': '2026-12-02T00:00:00Z',
    'deletedAt': null,
    'placeName': 'Mango Eatery',
    'placeAddress': '123 Mango Avenue',
    'placeLatitude': 10.3157,
    'placeLongitude': 123.8854,
    'placePhone': null,
    'placeEmail': null,
    'categoryCode': null,
    'ownerUserId': ownerUserId,
  };
}

void main() {
  final mapboxTarget = UserPlaceSyncTarget.fromRemotePlace(
    placePublicId: null,
    mapboxId: 'mapbox-1',
    placeName: 'Mango Eatery',
    placeAddress: null,
    latitude: 10.31571234,
    longitude: 123.88545678,
  )!;

  test(
    'saving a favorite sends a Mapbox snapshot and parses the response',
    () async {
      final adapter = FakeHttpClientAdapter((options) async {
        return jsonResponse(favoriteResponse(), statusCode: 201);
      });
      final api = UserPlacesApi(fakeDio(adapter));

      final favorite = await api.saveFavorite(mapboxTarget);

      expect(favorite.userPublicId, 'server-user');
      expect(favorite.place.placeLatitude, 10.3157);
      expect(favorite.createdAt, DateTime.utc(2026, 12, 1));
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/favorites');
      expect(request.data, {
        'mapboxId': 'mapbox-1',
        'placeName': 'Mango Eatery',
        'placeLatitude': 10.315712,
        'placeLongitude': 123.885457,
      });
    },
  );

  test(
    'deleting a favorite uses the account id and an encoded target',
    () async {
      final adapter = FakeHttpClientAdapter(
        (options) async => ResponseBody.fromString('', 204),
      );
      final api = UserPlacesApi(fakeDio(adapter));
      final target = UserPlaceSyncTarget.fromRemotePlace(
        placePublicId: null,
        mapboxId: 'mapbox/with?chars',
        placeName: 'Mango Eatery',
        placeAddress: null,
        latitude: 10.3157,
        longitude: 123.8854,
      )!;

      await api.removeFavorite(userPublicId: 'server-user', target: target);

      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(
        request.path,
        '/api/favorites/server-user/mapbox/mapbox%2Fwith%3Fchars',
      );
    },
  );

  test(
    'deleting a history row uses the account id and an encoded target',
    () async {
      final adapter = FakeHttpClientAdapter(
        (options) async => ResponseBody.fromString('', 204),
      );
      final api = UserPlacesApi(fakeDio(adapter));
      final target = UserPlaceSyncTarget.fromRemotePlace(
        placePublicId: null,
        mapboxId: 'mapbox/with?chars',
        placeName: 'Mango Eatery',
        placeAddress: null,
        latitude: 10.3157,
        longitude: 123.8854,
      )!;

      await api.removeHistory(userPublicId: 'server-user', target: target);

      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(
        request.path,
        '/api/history/server-user/mapbox/mapbox%2Fwith%3Fchars',
      );
    },
  );

  test('favorites are fetched with deleted rows included', () async {
    final adapter = FakeHttpClientAdapter((options) async {
      return jsonResponse([favoriteResponse()]);
    });
    final api = UserPlacesApi(fakeDio(adapter));

    final favorites = await api.fetchFavorites();

    expect(favorites.single.place.mapboxId, 'mapbox-1');
    final request = adapter.requests.single;
    expect(request.path, '/api/favorites');
    expect(request.queryParameters, {'includeDeleted': true});
  });

  test('recording a catalog history view sends the place id', () async {
    const placePublicId = '22222222-2222-2222-2222-222222222222';
    final target = UserPlaceSyncTarget.fromRemotePlace(
      placePublicId: placePublicId,
      mapboxId: null,
      placeName: 'Catalog place',
      placeAddress: null,
      latitude: 10.3,
      longitude: 123.9,
    )!;
    final adapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'userPublicId': 'server-user',
        'placePublicId': placePublicId,
        'mapboxId': null,
        'firstViewedAt': '2026-12-01T00:00:00Z',
        'lastViewedAt': '2026-12-02T00:00:00Z',
        'viewCount': 2,
        'updatedAt': '2026-12-02T00:00:00Z',
        'deletedAt': null,
        'placeName': 'Catalog place',
        'placeAddress': null,
        'placeLatitude': 10.3,
        'placeLongitude': 123.9,
        'placePhone': null,
        'placeEmail': null,
        'categoryCode': null,
        'ownerUserId': null,
      });
    });
    final api = UserPlacesApi(fakeDio(adapter));

    final history = await api.recordHistory(target);

    expect(history.viewCount, 2);
    expect(adapter.requests.single.data, {'placePublicId': placePublicId});
  });

  test('api validation failures are exposed as ApiFailure', () async {
    final adapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'errors': {
          'mapboxId': ['A Mapbox location is required.'],
        },
      }, statusCode: 400);
    });
    final api = UserPlacesApi(fakeDio(adapter));

    await expectLater(
      api.saveFavorite(mapboxTarget),
      throwsA(
        isA<ApiFailure>()
            .having(
              (failure) => failure.kind,
              'kind',
              ApiFailureKind.validation,
            )
            .having(
              (failure) => failure.fieldErrors['mapboxId'],
              'fieldErrors.mapboxId',
              'A Mapbox location is required.',
            ),
      ),
    );
  });
}
