import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/features/home/data/models/pinned_location.dart';

class PlaceRepository {
  PlaceRepository(this._db);

  final AppDatabase _db;

  static PlaceRepository? _instance;
  static PlaceRepository get instance =>
      _instance ??= PlaceRepository(AppDatabase.instance);

  Future<List<PinnedLocation>> getLocalPlacesByCategory(String category) async {
    final results = await _db.placeDao.getLocalByCategory(category.trim());
    return results
        .map(
          (place) => PinnedLocation(
            name: place.name,
            address: place.address ?? 'Partner Business',
            latitude: place.latitude,
            longitude: place.longitude,
            phone: place.phone,
            email: place.email,
            logoUrl: place.logoUrl,
            isCustomLocation: true,
          ),
        )
        .toList();
  }

  Future<void> insertLocalPlace({
    required String name,
    required String category,
    required double latitude,
    required double longitude,
    required String email,
    String? logoUrl,
    String? address,
    String? phone,
  }) {
    return _db.transaction(() async {
      final user = await _db.profileDao.getCurrentUser();
      await _db.placeDao.insertLocalPlace(
        name: name.trim(),
        category: category.trim(),
        latitude: latitude,
        longitude: longitude,
        email: email.trim(),
        ownerUserId: user?.id,
        logoUrl: _clean(logoUrl),
        address: _clean(address),
        phone: _clean(phone),
      );
    });
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
