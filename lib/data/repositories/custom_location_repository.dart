import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:drift/drift.dart';

class CustomLocationRepository {
  final AppDatabase _database;

  static CustomLocationRepository? _instance;
  static CustomLocationRepository get instance =>
      _instance ??= CustomLocationRepository();

  CustomLocationRepository({AppDatabase? database})
      : _database = database ?? AppDatabase();

  Future<List<PinnedLocation>> getLocationsByCategory(String category) async {
    final results = await _database.getLocationsByCategory(category);
    return results
        .map(
          (loc) => PinnedLocation(
            name: loc.name,
            address: loc.address ?? 'Partner Business',
            latitude: loc.latitude,
            longitude: loc.longitude,
          ),
        )
        .toList();
  }

  Future<int> insertCustomLocation({
    required String name,
    required String category,
    required double latitude,
    required double longitude,
    String? logoUrl,
    String? address,
    String? phone,
  }) {
    return _database.insertLocation(
      CustomLocationsCompanion.insert(
        name: name,
        category: category,
        latitude: latitude,
        longitude: longitude,
        logoUrl: Value(logoUrl),
        address: Value(address),
        phone: Value(phone),
      ),
    );
  }
}
