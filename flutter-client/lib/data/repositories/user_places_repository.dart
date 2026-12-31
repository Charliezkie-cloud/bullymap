import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/place_source.dart';
import 'package:bullymap/data/models/enums/user_place_sync_operation.dart';
import 'package:bullymap/data/models/user_place.dart';
import 'package:bullymap/data/models/user_place_sync_target.dart';
import 'package:bullymap/data/services/user_places_sync_service.dart';

typedef _SyncActor = ({String localUserId, String serverUserId});

class UserPlacesRepository {
  UserPlacesRepository(
    this._db, {
    this.authSession,
    this.onSyncRequested,
  });

  final AppDatabase _db;
  final AuthSession? authSession;
  final void Function()? onSyncRequested;

  static UserPlacesRepository? _instance;
  static UserPlacesRepository get instance =>
      _instance ??= UserPlacesRepository(
        AppDatabase.instance,
        authSession: AuthSession.instance,
        onSyncRequested: () => UserPlacesSyncService.instance.kick(force: true),
      );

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
    final actor = _syncActor(user);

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
          final row = await _db.userHistoryDao.recordMapboxViewSaved(
            user.id,
            snapshot.mapboxId,
            name: snapshot.name,
            address: snapshot.address,
            latitude: snapshot.latitude,
            longitude: snapshot.longitude,
            timestamp: now,
          );
          await _queueHistory(actor, row, now);
          return;
        }

        final legacy = await _db.userHistoryDao
            .findActiveLegacyPlaceAtCoordinates(
              user.id,
              snapshot.latitude,
              snapshot.longitude,
            );
        if (legacy?.placeId != null) {
          final row = await _db.userHistoryDao.recordViewSaved(
            user.id,
            legacy!.placeId!,
            timestamp: now,
          );
          await _queueHistory(actor, row, now);
          return;
        }

        final row = await _db.userHistoryDao.recordMapboxViewSaved(
          user.id,
          snapshot.mapboxId,
          name: snapshot.name,
          address: snapshot.address,
          latitude: snapshot.latitude,
          longitude: snapshot.longitude,
          timestamp: now,
        );
        await _queueHistory(actor, row, now);
      });
      _requestSync(actor);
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
      final row = await _db.userHistoryDao.recordViewSaved(
        user.id,
        place.id,
        timestamp: now,
      );
      await _queueHistory(actor, row, now);
    });
    _requestSync(actor);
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

    final actor = _syncActor(user);
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final row = await _db.userFavoriteDao.findActiveById(user.id, id);
      if (row == null) return;
      await _db.userFavoriteDao.removeById(user.id, id, timestamp: now);
      await _queueFavorite(actor, row, false, now);
    });
    _requestSync(actor);
  }

  Future<void> removeHistory(String id) async {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) return;

    final actor = _syncActor(user);
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final row = await _db.userHistoryDao.findActiveById(user.id, id);
      if (row == null) return;
      await _db.userHistoryDao.removeById(user.id, id, timestamp: now);
      await _queueHistoryRemoval(actor, row, now);
    });
    _requestSync(actor);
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
    final actor = _syncActor(user);

    if (!isCustomLocation && cleanedMapboxId != null) {
      final snapshot = _validateSnapshot(
        mapboxId: cleanedMapboxId,
        name: name,
        address: address,
        latitude: latitude,
        longitude: longitude,
      );

      final added = await _db.transaction(() async {
        final active = await _db.userFavoriteDao.findActiveByMapbox(
          user.id,
          snapshot.mapboxId,
        );
        if (active != null) {
          final result = await _db.userFavoriteDao.toggleMapboxSaved(
            user.id,
            snapshot.mapboxId,
            name: snapshot.name,
            address: snapshot.address,
            latitude: snapshot.latitude,
            longitude: snapshot.longitude,
            timestamp: now,
          );
          await _queueFavorite(actor, result.row, result.isFavorite, now);
          return result.isFavorite;
        }

        final legacy = await _db.userFavoriteDao
            .findActiveLegacyPlaceAtCoordinates(
              user.id,
              snapshot.latitude,
              snapshot.longitude,
            );
        if (legacy?.placeId != null) {
          final result = await _db.userFavoriteDao.toggleSaved(
            user.id,
            legacy!.placeId!,
            timestamp: now,
          );
          await _queueFavorite(actor, result.row, result.isFavorite, now);
          return result.isFavorite;
        }

        final result = await _db.userFavoriteDao.toggleMapboxSaved(
          user.id,
          snapshot.mapboxId,
          name: snapshot.name,
          address: snapshot.address,
          latitude: snapshot.latitude,
          longitude: snapshot.longitude,
          timestamp: now,
        );
        await _queueFavorite(actor, result.row, result.isFavorite, now);
        return result.isFavorite;
      });
      _requestSync(actor);
      return added;
    }

    final source = isCustomLocation
        ? PlaceSource.localCustom
        : PlaceSource.mapbox;

    final added = await _db.transaction(() async {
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
      final result = await _db.userFavoriteDao.toggleSaved(
        user.id,
        place.id,
        timestamp: now,
      );
      await _queueFavorite(actor, result.row, result.isFavorite, now);
      return result.isFavorite;
    });
    _requestSync(actor);
    return added;
  }

  _SyncActor? _syncActor(UserRow user) {
    final auth = authSession;
    if (auth == null || !auth.isSignedIn) return null;
    final session = auth.currentSession;
    if (session == null) return null;
    return (localUserId: user.id, serverUserId: session.userId);
  }

  Future<void> _queueFavorite(
    _SyncActor? actor,
    UserFavoriteRow favorite,
    bool isFavorite,
    DateTime now,
  ) async {
    if (actor == null) return;
    final place = favorite.placeId == null
        ? null
        : await _db.placeDao.findById(favorite.placeId!);
    final target = UserPlaceSyncTarget.fromFavorite(favorite, place);
    if (target == null) {
      await _db.userPlaceSyncDao.markFavoriteLocalOnly(favorite.id);
      return;
    }
    await _db.userPlaceSyncDao.markFavoriteSyncable(favorite.id);
    await _db.userPlaceSyncDao.enqueue(
      localUserId: actor.localUserId,
      serverUserId: actor.serverUserId,
      operation: isFavorite
          ? UserPlaceSyncOperation.favoriteSave
          : UserPlaceSyncOperation.favoriteRemove,
      target: target,
      sortAt: now,
      priority: 1,
    );
  }

  Future<void> _queueHistory(
    _SyncActor? actor,
    UserHistoryRow history,
    DateTime now,
  ) async {
    if (actor == null) return;
    final place = history.placeId == null
        ? null
        : await _db.placeDao.findById(history.placeId!);
    final target = UserPlaceSyncTarget.fromHistory(history, place);
    if (target == null) {
      await _db.userPlaceSyncDao.markHistoryLocalOnly(history.id);
      return;
    }
    await _db.userPlaceSyncDao.markHistorySyncable(history.id);
    await _db.userPlaceSyncDao.enqueue(
      localUserId: actor.localUserId,
      serverUserId: actor.serverUserId,
      operation: UserPlaceSyncOperation.historyRecord,
      target: target,
      sortAt: now,
      priority: 1,
    );
  }

  Future<void> _queueHistoryRemoval(
    _SyncActor? actor,
    UserHistoryRow history,
    DateTime now,
  ) async {
    if (actor == null) return;
    final place = history.placeId == null
        ? null
        : await _db.placeDao.findById(history.placeId!);
    final target = UserPlaceSyncTarget.fromHistory(history, place);
    if (target == null) return;
    await _db.userPlaceSyncDao.markHistorySyncable(history.id);
    await _db.userPlaceSyncDao.enqueue(
      localUserId: actor.localUserId,
      serverUserId: actor.serverUserId,
      operation: UserPlaceSyncOperation.historyRemove,
      target: target,
      sortAt: now,
      priority: 1,
    );
  }

  void _requestSync(_SyncActor? actor) {
    if (actor == null) return;
    onSyncRequested?.call();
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
