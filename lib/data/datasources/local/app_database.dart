import 'package:bullymap/data/models/custom_locations.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [CustomLocations])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'bullymap_db');
  }

  Future<List<CustomLocation>> getLocationsByCategory(String category) {
    return (select(customLocations)..where((tbl) => tbl.category.equals(category))).get();
  }

  Future<List<CustomLocation>> getAllLocations() {
    return select(customLocations).get();
  }

  Future<int> insertLocation(CustomLocationsCompanion location) {
    return into(customLocations).insert(location);
  }
}
