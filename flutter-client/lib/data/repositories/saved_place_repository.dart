import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/place_source.dart';
import 'package:bullymap/data/models/saved_place.dart';

class SavedPlaceRepository {
  SavedPlaceRepository(this._db);

  final AppDatabase _db;

  static SavedPlaceRepository? _instance;
  static SavedPlaceRepository get instance =>
      _instance ??= SavedPlaceRepository(AppDatabase.instance);

  Stream<List<SavedPlace>> watchHistory({int? limit = 5}) async* {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) {
      yield const <SavedPlace>[];
      return;
    }

    yield* _db.userHistoryDao
        .watchForUser(user.id, limit: limit)
        .map(
          (rows) => rows
              .map((row) => _savedPlaceFromHistory(row.history, row.place))
              .toList(),
        );
  }

  Stream<List<SavedPlace>> watchFavorites({int? limit = 5}) async* {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) {
      yield const <SavedPlace>[];
      return;
    }

    yield* _db.userFavoriteDao
        .watchForUser(user.id, limit: limit)
        .map(
          (rows) => rows
              .map((row) => _savedPlaceFromFavorite(row.favorite, row.place))
              .toList(),
        );
  }

  Future<void> recordVisit({
    required String name,
    required double latitude,
    required double longitude,
    String? address,
    String? phone,
    String? email,
    String? logoUrl,
    bool isCustomLocation = false,
  }) async {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) return;

    final now = DateTime.now().toUtc();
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
  }) async {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) return false;

    return _db.userFavoriteDao.isFavoriteAtCoordinates(
      user.id,
      latitude,
      longitude,
    );
  }

  Future<void> removeFavorite(String id) async {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) return;

    await _db.userFavoriteDao.remove(user.id, id);
  }

  Future<bool?> toggleFavorite({
    required String name,
    required double latitude,
    required double longitude,
    String? address,
    String? phone,
    String? email,
    String? logoUrl,
    bool isCustomLocation = false,
  }) async {
    final user = await _db.profileDao.getCurrentUser();
    if (user == null) return null;

    final now = DateTime.now().toUtc();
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

  static SavedPlace _savedPlaceFromFavorite(
    UserFavoriteRow favorite,
    PlaceRow place,
  ) {
    return SavedPlace(
      id: place.id,
      name: place.name,
      address: place.address,
      latitude: place.latitude,
      longitude: place.longitude,
      timestamp: favorite.createdAt.toLocal(),
      phone: place.phone,
      email: place.email,
      logoUrl: place.logoUrl,
      isCustomLocation: _isCustomLocation(place),
    );
  }

  static SavedPlace _savedPlaceFromHistory(
    UserHistoryRow history,
    PlaceRow place,
  ) {
    return SavedPlace(
      id: place.id,
      name: place.name,
      address: place.address,
      latitude: place.latitude,
      longitude: place.longitude,
      timestamp: history.lastViewedAt.toLocal(),
      phone: place.phone,
      email: place.email,
      logoUrl: place.logoUrl,
      isCustomLocation: _isCustomLocation(place),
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
