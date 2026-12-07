import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/custom_locations.dart';
import 'package:drift/drift.dart';

part 'custom_location_dao.g.dart';

@DriftAccessor(tables: [CustomLocations])
class CustomLocationDao extends DatabaseAccessor<AppDatabase>
    with _$CustomLocationDaoMixin {
  CustomLocationDao(super.db);

  Future<List<CustomLocation>> getByCategory(String category) {
    return (select(
      customLocations,
    )..where((tbl) => tbl.category.equals(category))).get();
  }

  Future<List<CustomLocation>> getAll() {
    return select(customLocations).get();
  }

  Future<int> insert(CustomLocationsCompanion location) {
    return into(customLocations).insert(location);
  }
}
