import 'package:bullymap/data/datasources/local/app_database.steps.dart';
import 'package:bullymap/data/datasources/local/custom_location_dao.dart';
import 'package:bullymap/data/datasources/local/favorite_dao.dart';
import 'package:bullymap/data/datasources/local/history_dao.dart';
import 'package:bullymap/data/datasources/local/profile_dao.dart';
import 'package:bullymap/data/models/custom_locations.dart';
import 'package:bullymap/data/models/favorites.dart';
import 'package:bullymap/data/models/history.dart';
import 'package:bullymap/data/models/profiles.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [CustomLocations, Profiles, History, Favorites],
  daos: [CustomLocationDao, ProfileDao, HistoryDao, FavoriteDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  static String databaseName = "bullymap_db";

  static AppDatabase? _instance;

  static AppDatabase get instance => _instance ??= AppDatabase();

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) => m.createAll(),
      onUpgrade: stepByStep(
        from1To2: (m, schema) async {
          await m.createTable(schema.profiles);
          await m.createIndex(schema.idxProfilesEmail);
        },
        from2To3: (m, schema) async {
          // Rows saved before v3 have no owner email, and the new column is
          // NOT NULL: backfill a placeholder so no advertised location is lost.
          await m.alterTable(
            // TableMigration is drift's supported way to add a NOT NULL column
            // to a populated table; the class is still marked experimental.
            // ignore: experimental_member_use
            TableMigration(
              schema.customLocations,
              newColumns: [schema.customLocations.email],
              columnTransformer: {
                schema.customLocations.email: const Constant(
                  'unknown@example.com',
                ),
              },
            ),
          );
        },
        from3To4: (m, schema) async {
          await m.createTable(schema.history);
          await m.createTable(schema.favorites);
          await m.createIndex(schema.idxHistoryPlace);
          await m.createIndex(schema.idxHistoryLastVisited);
          await m.createIndex(schema.idxFavoritesPlace);
          await m.createIndex(schema.idxFavoritesCreated);
        },
      ),
    );
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(name: databaseName);
  }
}
