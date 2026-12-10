import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/datasources/local/favorite_dao.dart';
import 'package:bullymap/data/datasources/local/history_dao.dart';
import 'package:bullymap/data/datasources/local/profile_dao.dart';
import 'package:bullymap/data/models/saved_place.dart';
import 'package:drift/drift.dart';

class SavedPlaceRepository {
  SavedPlaceRepository(this._profileDao, this._historyDao, this._favoriteDao);

  final ProfileDao _profileDao;
  final HistoryDao _historyDao;
  final FavoriteDao _favoriteDao;

  static SavedPlaceRepository? _instance;

  static SavedPlaceRepository get instance =>
      _instance ??= SavedPlaceRepository(
        AppDatabase.instance.profileDao,
        AppDatabase.instance.historyDao,
        AppDatabase.instance.favoriteDao,
      );

  Stream<List<SavedPlace>> watchHistory({int? limit = 5}) {
    return _historyDao
        .watchRecent(limit: limit)
        .map((rows) => rows.map((row) => row.toSavedPlace()).toList());
  }

  Stream<List<SavedPlace>> watchFavorites({int? limit = 5}) {
    return _favoriteDao
        .watchAll(limit: limit)
        .map((rows) => rows.map((row) => row.toSavedPlace()).toList());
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
    final profile = await _profileDao.getLatest();
    if (profile == null) return;

    final now = DateTime.now();
    await _historyDao.recordVisit(
      HistoryCompanion.insert(
        name: name.trim(),
        latitude: latitude,
        longitude: longitude,
        address: Value(_clean(address)),
        phone: Value(_clean(phone)),
        email: Value(_clean(email)),
        logoUrl: Value(_clean(logoUrl)),
        isCustomLocation: Value(isCustomLocation),
        lastVisitedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<bool> isFavorite({
    required double latitude,
    required double longitude,
  }) async {
    final row = await _favoriteDao.findByCoordinates(latitude, longitude);
    return row != null;
  }

  Future<void> removeFavorite(String id) => _favoriteDao.deleteById(id);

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
    final profile = await _profileDao.getLatest();
    if (profile == null) return null;

    final now = DateTime.now();
    return _favoriteDao.toggle(
      FavoritesCompanion.insert(
        name: name.trim(),
        latitude: latitude,
        longitude: longitude,
        address: Value(_clean(address)),
        phone: Value(_clean(phone)),
        email: Value(_clean(email)),
        logoUrl: Value(_clean(logoUrl)),
        isCustomLocation: Value(isCustomLocation),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

extension HistoryRowMapper on HistoryRow {
  SavedPlace toSavedPlace() {
    return SavedPlace(
      id: id,
      name: name,
      address: address,
      latitude: latitude,
      longitude: longitude,
      timestamp: lastVisitedAt,
      phone: phone,
      email: email,
      logoUrl: logoUrl,
      isCustomLocation: isCustomLocation,
    );
  }
}

extension FavoriteRowMapper on FavoriteRow {
  SavedPlace toSavedPlace() {
    return SavedPlace(
      id: id,
      name: name,
      address: address,
      latitude: latitude,
      longitude: longitude,
      timestamp: createdAt,
      phone: phone,
      email: email,
      logoUrl: logoUrl,
      isCustomLocation: isCustomLocation,
    );
  }
}
