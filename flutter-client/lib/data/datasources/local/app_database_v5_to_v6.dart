part of 'app_database.dart';

extension _V5ToV6Migration on AppDatabase {
  Future<void> _migrateV5ToV6(Migrator m, Schema6 schema) async {
    final favorites = await _readV5Favorites();
    final histories = await _readV5Histories();

    await customStatement(
      'ALTER TABLE "UserFavorites" RENAME TO "legacy_v5_favorites"',
    );
    await customStatement(
      'ALTER TABLE "UserHistories" RENAME TO "legacy_v5_histories"',
    );
    await customStatement(
      'DROP INDEX IF EXISTS "idx_user_favorites_user_created"',
    );
    await customStatement('DROP INDEX IF EXISTS "idx_user_favorites_place"');
    await customStatement(
      'DROP INDEX IF EXISTS "idx_user_histories_user_last_viewed"',
    );
    await customStatement('DROP INDEX IF EXISTS "idx_user_histories_place"');

    await m.createTable(schema.userFavorites);
    await m.createTable(schema.userHistories);
    await m.createIndex(schema.idxUserFavoritesUserCreated);
    await m.createIndex(schema.idxUserFavoritesPlace);
    await m.createIndex(schema.idxUserFavoritesUserPlace);
    await m.createIndex(schema.idxUserFavoritesUserMapbox);
    await m.createIndex(schema.idxUserHistoriesUserLastViewed);
    await m.createIndex(schema.idxUserHistoriesPlace);
    await m.createIndex(schema.idxUserHistoriesUserPlace);
    await m.createIndex(schema.idxUserHistoriesUserMapbox);

    final uuid = const Uuid();
    await batch((batch) {
      for (final row in favorites) {
        batch.insert(
          userFavorites,
          UserFavoritesCompanion.insert(
            id: Value(uuid.v7()),
            userId: row.userId,
            placeId: Value(row.placeId),
            createdAt: Value(row.createdAt),
            updatedAt: Value(row.updatedAt),
            deletedAt: Value(row.deletedAt),
          ),
        );
      }
      for (final row in histories) {
        batch.insert(
          userHistories,
          UserHistoriesCompanion.insert(
            id: Value(uuid.v7()),
            userId: row.userId,
            placeId: Value(row.placeId),
            firstViewedAt: Value(row.firstViewedAt),
            lastViewedAt: Value(row.lastViewedAt),
            viewCount: Value(row.viewCount),
            updatedAt: Value(row.updatedAt),
            deletedAt: Value(row.deletedAt),
          ),
        );
      }
    });

    final migratedFavorites = await customSelect(
      'SELECT COUNT(*) AS count FROM "UserFavorites"',
    ).getSingle();
    final migratedHistories = await customSelect(
      'SELECT COUNT(*) AS count FROM "UserHistories"',
    ).getSingle();
    if (migratedFavorites.read<int>('count') != favorites.length ||
        migratedHistories.read<int>('count') != histories.length) {
      throw StateError(
        'Favorite or history data was not fully migrated to v6.',
      );
    }

    await customStatement('DROP TABLE "legacy_v5_favorites"');
    await customStatement('DROP TABLE "legacy_v5_histories"');
  }

  Future<List<_LegacyFavoriteV5>> _readV5Favorites() async {
    final rows = await customSelect(
      'SELECT "user_id", "place_id", "created_at", "updated_at", '
      '"deleted_at" FROM "UserFavorites"',
    ).get();
    return rows
        .map(
          (row) => _LegacyFavoriteV5(
            userId: _requiredString(row.data['user_id'], 'favorites.user_id'),
            placeId: _requiredString(
              row.data['place_id'],
              'favorites.place_id',
            ),
            createdAt: _requiredUtcDateTime(
              row.data['created_at'],
              'favorites.created_at',
            ),
            updatedAt: _requiredUtcDateTime(
              row.data['updated_at'],
              'favorites.updated_at',
            ),
            deletedAt: _optionalUtcDateTime(row.data['deleted_at']),
          ),
        )
        .toList();
  }

  Future<List<_LegacyHistoryV5>> _readV5Histories() async {
    final rows = await customSelect(
      'SELECT "user_id", "place_id", "first_viewed_at", "last_viewed_at", '
      '"view_count", "updated_at", "deleted_at" FROM "UserHistories"',
    ).get();
    return rows
        .map(
          (row) => _LegacyHistoryV5(
            userId: _requiredString(row.data['user_id'], 'histories.user_id'),
            placeId: _requiredString(
              row.data['place_id'],
              'histories.place_id',
            ),
            firstViewedAt: _requiredUtcDateTime(
              row.data['first_viewed_at'],
              'histories.first_viewed_at',
            ),
            lastViewedAt: _requiredUtcDateTime(
              row.data['last_viewed_at'],
              'histories.last_viewed_at',
            ),
            viewCount: _requiredInt(
              row.data['view_count'],
              'histories.view_count',
            ),
            updatedAt: _requiredUtcDateTime(
              row.data['updated_at'],
              'histories.updated_at',
            ),
            deletedAt: _optionalUtcDateTime(row.data['deleted_at']),
          ),
        )
        .toList();
  }

  static String _requiredString(Object? value, String field) {
    if (value is String) return value;
    throw StateError('Expected a string for $field, got $value');
  }

  static int _requiredInt(Object? value, String field) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw StateError('Expected an integer for $field, got $value');
  }

  static DateTime _requiredUtcDateTime(Object? value, String field) {
    return _dateTime(value, field).toUtc();
  }

  static DateTime? _optionalUtcDateTime(Object? value) {
    if (value == null) return null;
    return _dateTime(value, 'deleted_at').toUtc();
  }

  static DateTime _dateTime(Object? value, String field) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.parse(value);
    throw StateError('Expected a date for $field, got $value');
  }
}

class _LegacyFavoriteV5 {
  const _LegacyFavoriteV5({
    required this.userId,
    required this.placeId,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  final String userId;
  final String placeId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

class _LegacyHistoryV5 {
  const _LegacyHistoryV5({
    required this.userId,
    required this.placeId,
    required this.firstViewedAt,
    required this.lastViewedAt,
    required this.viewCount,
    required this.updatedAt,
    required this.deletedAt,
  });

  final String userId;
  final String placeId;
  final DateTime firstViewedAt;
  final DateTime lastViewedAt;
  final int viewCount;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}
