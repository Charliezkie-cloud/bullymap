import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/datasources/local/custom_location_dao.dart';
import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:drift/drift.dart';

class CustomLocationRepository {
  CustomLocationRepository(this._dao);

  final CustomLocationDao _dao;

  static CustomLocationRepository? _instance;
  static CustomLocationRepository get instance => _instance ??=
      CustomLocationRepository(AppDatabase.instance.customLocationDao);

  Future<List<PinnedLocation>> getLocationsByCategory(String category) async {
    final results = await _dao.getByCategory(category.trim());
    return results
        .map(
          (loc) => PinnedLocation(
            name: loc.name,
            address: loc.address ?? 'Partner Business',
            latitude: loc.latitude,
            longitude: loc.longitude,
            phone: loc.phone,
            email: loc.email,
            logoUrl: loc.logoUrl,
            isCustomLocation: true,
          ),
        )
        .toList();
  }

  Future<int> insertCustomLocation({
    required String name,
    required String category,
    required double latitude,
    required double longitude,
    required String email,
    String? logoUrl,
    String? address,
    String? phone,
  }) {
    return _dao.insert(
      CustomLocationsCompanion.insert(
        name: name.trim(),
        category: category.trim(),
        latitude: latitude,
        longitude: longitude,
        email: email.trim(),
        logoUrl: Value(_clean(logoUrl)),
        address: Value(_clean(address)),
        phone: Value(_clean(phone)),
      ),
    );
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
