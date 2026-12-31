import 'package:bullymap/data/datasources/local/app_database.steps.dart';
import 'package:bullymap/data/datasources/local/place_dao.dart';
import 'package:bullymap/data/datasources/local/profile_dao.dart';
import 'package:bullymap/data/datasources/local/user_favorite_dao.dart';
import 'package:bullymap/data/datasources/local/user_history_dao.dart';
import 'package:bullymap/data/datasources/local/user_place_sync_dao.dart';
import 'package:bullymap/data/models/categories.dart';
import 'package:bullymap/data/models/category_seeds.dart';
import 'package:bullymap/data/models/enums/place_source.dart';
import 'package:bullymap/data/models/enums/place_submission_status.dart';
import 'package:bullymap/data/models/enums/user_place_sync_operation.dart';
import 'package:bullymap/data/models/enums/user_role.dart';
import 'package:bullymap/data/models/place_submissions.dart';
import 'package:bullymap/data/models/places.dart';
import 'package:bullymap/data/models/profiles.dart';
import 'package:bullymap/data/models/user_favorites.dart';
import 'package:bullymap/data/models/user_histories.dart';
import 'package:bullymap/data/models/user_place_sync_entries.dart';
import 'package:bullymap/data/models/users.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

part 'app_database.g.dart';
part 'app_database_v4_to_v5.dart';
part 'app_database_v5_to_v6.dart';

@DriftDatabase(
  tables: [
    Users,
    Profiles,
    Categories,
    Places,
    PlaceSubmissions,
    UserFavorites,
    UserHistories,
    UserPlaceSyncEntries,
  ],
  daos: [
    PlaceDao,
    ProfileDao,
    UserFavoriteDao,
    UserHistoryDao,
    UserPlaceSyncDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  static String databaseName = "bullymap_db";

  static AppDatabase? _instance;

  static AppDatabase get instance => _instance ??= AppDatabase();

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
        await _seedCategories();
      },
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
        from4To5: (m, schema) => _migrateV4ToV5(m, schema),
        from5To6: _migrateV5ToV6,
        from6To7: (m, schema) async {
          await m.addColumn(
            schema.userFavorites,
            schema.userFavorites.remoteSyncedAt,
          );
          await m.addColumn(
            schema.userFavorites,
            schema.userFavorites.isLocalOnly,
          );
          await m.addColumn(
            schema.userHistories,
            schema.userHistories.remoteSyncedAt,
          );
          await m.addColumn(
            schema.userHistories,
            schema.userHistories.isLocalOnly,
          );
          await m.createTable(schema.userPlaceSyncEntries);
          await m.createIndex(schema.idxUserPlaceSyncOrder);
          await m.createIndex(schema.idxUserPlaceSyncTarget);
        },
      ),
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _seedCategories() async {
    final now = DateTime.now().toUtc();
    await batch((batch) {
      batch.insertAll(
        categories,
        categorySeeds
            .map(
              (seed) => CategoriesCompanion.insert(
                code: seed.code,
                name: seed.name,
                iconKey: Value(seed.iconKey),
                sortOrder: Value(seed.sortOrder),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            )
            .toList(),
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(name: databaseName);
  }
}
