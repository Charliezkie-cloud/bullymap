import 'package:bullymap/data/datasources/local/app_database.steps.dart';
import 'package:bullymap/data/models/custom_locations.dart';
import 'package:bullymap/data/models/profiles.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [CustomLocations, Profiles])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) => m.createAll(),
      onUpgrade: stepByStep(
        from1To2: (m, schema) async {
          await m.createTable(schema.profiles);
          await m.createIndex(schema.idxProfilesEmail);
        },
      ),
    );
  }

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
