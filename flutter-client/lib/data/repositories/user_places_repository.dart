import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/place_source.dart';
import 'package:bullymap/data/models/user_place.dart';

class UserPlacesRepository {
  UserPlacesRepository(this._db);

  final AppDatabase _db;

  static UserPlacesRepository? _instance;
  static UserPlacesRepository get instance =>
      _instance ??= UserPlacesRepository(AppDatabase.instance);

  Stream<List<UserPlace>> watchHistory({int? limit = 5}) async* {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) {
      yield const <UserPlace>[];
      return;
    }

    yield* _db.userHistoryDao
        .watchForUser(user.id, limit: limit)
        .map(
          (rows) => rows
              .map(
                (row) => _resolve(
                  row.history.id,
                  row.history.placeId,
                  row.history.mapboxId,
                  row.history.name,
                  row.history.address,
                  row.history.latitude,
                  row.history.longitude,
                  row.history.lastViewedAt,
                  row.place,
                ),
              )
              .whereType<UserPlace>()
              .toList(),
        );
  }

  Stream<List<UserPlace>> watchFavorites({int? limit = 5}) async* {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) {
      yield const <UserPlace>[];
      return;
    }

    yield* _db.userFavoriteDao
        .watchForUser(user.id, limit: limit)
        .map(
          (rows) => rows
              .map(
                (row) => _resolve(
                  row.favorite.id,
                  row.favorite.placeId,
                  row.favorite.mapboxId,
                  row.favorite.name,
                  row.favorite.address,
                  row.favorite.latitude,
                  row.favorite.longitude,
                  row.favorite.createdAt,
                  row.place,
                ),
              )
              .whereType<UserPlace>()
              .toList(),
        );
  }

  Future<void> recordVisit({
    required String name,
    required double latitude,
    required double longitude,
    String? address,
    String? mapboxId,
    String? phone,
    String? email,
    String? logoUrl,
    bool isCustomLocation = false,
  }) async {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) return;

    final now = DateTime.now().toUtc();
    final cleanedMapboxId = _clean(mapboxId);

    if (!isCustomLocation && cleanedMapboxId != null) {
      final snapshot = _validateSnapshot(
        mapboxId: cleanedMapboxId,
        name: name,
        address: address,
        latitude: latitude,
        longitude: longitude,
      );

      await _db.transaction(() async {
        if (await _db.userHistoryDao.findActiveByMapbox(
              user.id,
              snapshot.mapboxId,
            ) !=
            null) {
          await _db.userHistoryDao.recordMapboxView(
            user.id,
            snapshot.mapboxId,
            name: snapshot.name,
            address: snapshot.address,
            latitude: snapshot.latitude,
            longitude: snapshot.longitude,
            timestamp: now,
          );
          return;
        }

        final legacy = await _db.userHistoryDao
            .findActiveLegacyPlaceAtCoordinates(
              user.id,
              snapshot.latitude,
              snapshot.longitude,
            );
        if (legacy?.placeId != null) {
          await _db.userHistoryDao.recordView(
            user.id,
            legacy!.placeId!,
            timestamp: now,
          );
          return;
        }

        await _db.userHistoryDao.recordMapboxView(
          user.id,
          snapshot.mapboxId,
          name: snapshot.name,
          address: snapshot.address,
          latitude: snapshot.latitude,
          longitude: snapshot.longitude,
          timestamp: now,
        );
      });
      return;
    }

    final source = isCustomLocation
        ? PlaceSource.localCustom
        : PlaceSource.mapbox;

    await _db.transaction(() async {
      final place = await _db.placeDao.findOrCreateSnapshot(
        name: name.trim(),
        latitude: latitude,
        longitude: longitude,
        source: source,
        ownerUserId: isCustomLocation ? user.id : null,
        address: _clean(address),
        phone: _clean(phone),
        email: _clean(email),
        logoUrl: _clean(logoUrl),
      );
      await _db.userHistoryDao.recordView(user.id, place.id, timestamp: now);
    });
  }

  Future<bool> isFavorite({
    required double latitude,
    required double longitude,
    String? mapboxId,
    bool isCustomLocation = false,
  }) async {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) return false;

    final cleanedMapboxId = _clean(mapboxId);
    if (!isCustomLocation && cleanedMapboxId != null) {
      if (await _db.userFavoriteDao.isFavoriteByMapbox(
        user.id,
        cleanedMapboxId,
      )) {
        return true;
      }

      final legacy = await _db.userFavoriteDao
          .findActiveLegacyPlaceAtCoordinates(user.id, latitude, longitude);
      return legacy != null;
    }

    return _db.userFavoriteDao.isFavoriteAtCoordinates(
      user.id,
      latitude,
      longitude,
    );
  }

  Future<void> removeFavorite(String id) async {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) return;

    await _db.userFavoriteDao.removeById(user.id, id);
  }

  Future<bool?> toggleFavorite({
    required String name,
    required double latitude,
    required double longitude,
    String? address,
    String? mapboxId,
    String? phone,
    String? email,
    String? logoUrl,
    bool isCustomLocation = false,
  }) async {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) return null;

    final now = DateTime.now().toUtc();
    final cleanedMapboxId = _clean(mapboxId);

    if (!isCustomLocation && cleanedMapboxId != null) {
      final snapshot = _validateSnapshot(
        mapboxId: cleanedMapboxId,
        name: name,
        address: address,
        latitude: latitude,
        longitude: longitude,
      );

      return _db.transaction(() async {
        final active = await _db.userFavoriteDao.findActiveByMapbox(
          user.id,
          snapshot.mapboxId,
        );
        if (active != null) {
          return _db.userFavoriteDao.toggleMapbox(
            user.id,
            snapshot.mapboxId,
            name: snapshot.name,
            address: snapshot.address,
            latitude: snapshot.latitude,
            longitude: snapshot.longitude,
            timestamp: now,
          );
        }

        final legacy = await _db.userFavoriteDao
            .findActiveLegacyPlaceAtCoordinates(
              user.id,
              snapshot.latitude,
              snapshot.longitude,
            );
        if (legacy?.placeId != null) {
          return _db.userFavoriteDao.toggle(
            user.id,
            legacy!.placeId!,
            timestamp: now,
          );
        }

        return _db.userFavoriteDao.toggleMapbox(
          user.id,
          snapshot.mapboxId,
          name: snapshot.name,
          address: snapshot.address,
          latitude: snapshot.latitude,
          longitude: snapshot.longitude,
          timestamp: now,
        );
      });
    }

    final source = isCustomLocation
        ? PlaceSource.localCustom
        : PlaceSource.mapbox;

    return _db.transaction(() async {
      final place = await _db.placeDao.findOrCreateSnapshot(
        name: name.trim(),
        latitude: latitude,
        longitude: longitude,
        source: source,
        ownerUserId: isCustomLocation ? user.id : null,
        address: _clean(address),
        phone: _clean(phone),
        email: _clean(email),
        logoUrl: _clean(logoUrl),
      );
      return _db.userFavoriteDao.toggle(user.id, place.id, timestamp: now);
    });
  }

  static UserPlace? _resolve(
    String id,
    String? placeId,
    String? mapboxId,
    String? snapshotName,
    String? snapshotAddress,
    double? snapshotLatitude,
    double? snapshotLongitude,
    DateTime timestamp,
    PlaceRow? place,
  ) {
    if (place != null) {
      return UserPlace(
        id: id,
        placeId: place.id,
        mapboxId: mapboxId,
        name: place.name,
        address: place.address,
        latitude: place.latitude,
        longitude: place.longitude,
        timestamp: timestamp.toLocal(),
        phone: place.phone,
        email: place.email,
        logoUrl: place.logoUrl,
        isCustomLocation: _isCustomLocation(place),
      );
    }

    if (placeId != null) return null;

    final name = _clean(snapshotName);
    final latitude = snapshotLatitude;
    final longitude = snapshotLongitude;
    if (name == null || latitude == null || longitude == null) return null;

    return UserPlace(
      id: id,
      mapboxId: mapboxId,
      name: name,
      address: _clean(snapshotAddress),
      latitude: latitude,
      longitude: longitude,
      timestamp: timestamp.toLocal(),
    );
  }

  static ({
    String mapboxId,
    String name,
    String? address,
    double latitude,
    double longitude,
  })
  _validateSnapshot({
    required String mapboxId,
    required String name,
    required double latitude,
    required double longitude,
    String? address,
  }) {
    final cleanedMapboxId = _clean(mapboxId);
    final cleanedName = _clean(name);
    final cleanedAddress = _clean(address);

    if (cleanedMapboxId == null || cleanedMapboxId.length > 255) {
      throw ArgumentError.value(mapboxId, 'mapboxId');
    }
    if (cleanedName == null || cleanedName.length > 100) {
      throw ArgumentError.value(name, 'name');
    }
    if (cleanedAddress != null && cleanedAddress.length > 255) {
      throw ArgumentError.value(address, 'address');
    }
    if (!latitude.isFinite || latitude < -90 || latitude > 90) {
      throw ArgumentError.value(latitude, 'latitude');
    }
    if (!longitude.isFinite || longitude < -180 || longitude > 180) {
      throw ArgumentError.value(longitude, 'longitude');
    }

    return (
      mapboxId: cleanedMapboxId,
      name: cleanedName,
      address: cleanedAddress,
      latitude: latitude,
      longitude: longitude,
    );
  }

  static bool _isCustomLocation(PlaceRow place) {
    return place.source == PlaceSource.localCustom || place.ownerUserId != null;
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
