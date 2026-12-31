import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/user_place_sync_operation.dart';
import 'package:bullymap/data/models/user_favorites.dart';
import 'package:bullymap/data/models/user_histories.dart';
import 'package:bullymap/data/models/user_place_sync_entries.dart';
import 'package:bullymap/data/models/user_place_sync_target.dart';
import 'package:drift/drift.dart';

part 'user_place_sync_dao.g.dart';

@DriftAccessor(tables: [UserPlaceSyncEntries, UserFavorites, UserHistories])
class UserPlaceSyncDao extends DatabaseAccessor<AppDatabase>
    with _$UserPlaceSyncDaoMixin {
  UserPlaceSyncDao(super.db);

  Future<void> enqueue({
    required String localUserId,
    required String serverUserId,
    required UserPlaceSyncOperation operation,
    required UserPlaceSyncTarget target,
    required DateTime sortAt,
    required int priority,
  }) {
    return into(userPlaceSyncEntries).insert(
      UserPlaceSyncEntriesCompanion.insert(
        localUserId: localUserId,
        serverUserId: serverUserId,
        operation: operation,
        placePublicId: Value(target.placePublicId),
        mapboxId: Value(target.mapboxId),
        placeName: Value(target.placeName),
        placeAddress: Value(target.placeAddress),
        latitude: Value(target.latitude),
        longitude: Value(target.longitude),
        priority: Value(priority),
        sortAt: sortAt,
      ),
    );
  }

  Future<List<UserPlaceSyncEntryRow>> pendingEntries({
    required String localUserId,
    required String serverUserId,
  }) {
    return (select(userPlaceSyncEntries)
          ..where(
            (entry) =>
                entry.localUserId.equals(localUserId) &
                entry.serverUserId.equals(serverUserId),
          )
          ..orderBy([
            (entry) => OrderingTerm.asc(entry.priority),
            (entry) => OrderingTerm.asc(entry.sortAt),
            (entry) => OrderingTerm.asc(entry.id),
          ]))
        .get();
  }

  Future<bool> deleteEntry(String id) async {
    final deleted = await (delete(
      userPlaceSyncEntries,
    )..where((entry) => entry.id.equals(id))).go();
    return deleted > 0;
  }

  Future<bool> hasPendingFavorite({
    required String localUserId,
    required String serverUserId,
    required UserPlaceSyncTarget target,
  }) async {
    final rows =
        await (select(userPlaceSyncEntries)..where((entry) {
              final matchesTarget = target.placePublicId != null
                  ? entry.placePublicId.equals(target.placePublicId!)
                  : entry.mapboxId.equals(target.mapboxId!);
              return entry.localUserId.equals(localUserId) &
                  entry.serverUserId.equals(serverUserId) &
                  matchesTarget &
                  (entry.operation.equalsValue(
                        UserPlaceSyncOperation.favoriteSave,
                      ) |
                      entry.operation.equalsValue(
                        UserPlaceSyncOperation.favoriteRemove,
                      ));
            }))
            .get();
    return rows.isNotEmpty;
  }

  Future<bool> hasPendingHistory({
    required String localUserId,
    required String serverUserId,
    required UserPlaceSyncTarget target,
  }) async {
    final rows =
        await (select(userPlaceSyncEntries)..where((entry) {
              final matchesTarget = target.placePublicId != null
                  ? entry.placePublicId.equals(target.placePublicId!)
                  : entry.mapboxId.equals(target.mapboxId!);
              return entry.localUserId.equals(localUserId) &
                  entry.serverUserId.equals(serverUserId) &
                  matchesTarget &
                  (entry.operation.equalsValue(
                        UserPlaceSyncOperation.historyRecord,
                      ) |
                      entry.operation.equalsValue(
                        UserPlaceSyncOperation.historyRemove,
                      ));
            }))
            .get();
    return rows.isNotEmpty;
  }

  Future<UserFavoriteRow?> findFavorite({
    required String userId,
    required String? placeId,
    required String? mapboxId,
  }) {
    final query = select(userFavorites)
      ..where(
        (favorite) =>
            favorite.userId.equals(userId) &
            (placeId != null
                ? favorite.placeId.equals(placeId)
                : favorite.mapboxId.equals(mapboxId!)),
      );
    return query.getSingleOrNull();
  }

  Future<UserHistoryRow?> findHistory({
    required String userId,
    required String? placeId,
    required String? mapboxId,
  }) {
    final query = select(userHistories)
      ..where(
        (history) =>
            history.userId.equals(userId) &
            (placeId != null
                ? history.placeId.equals(placeId)
                : history.mapboxId.equals(mapboxId!)),
      );
    return query.getSingleOrNull();
  }

  Future<void> markFavoriteSyncable(String id) {
    return (update(userFavorites)..where((row) => row.id.equals(id))).write(
      UserFavoritesCompanion(
        isLocalOnly: const Value(false),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> markFavoriteLocalOnly(String id) {
    return (update(userFavorites)..where((row) => row.id.equals(id))).write(
      UserFavoritesCompanion(
        isLocalOnly: const Value(true),
        remoteSyncedAt: const Value<DateTime?>(null),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> markHistorySyncable(String id) {
    return (update(userHistories)..where((row) => row.id.equals(id))).write(
      UserHistoriesCompanion(
        isLocalOnly: const Value(false),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> markHistoryLocalOnly(String id) {
    return (update(userHistories)..where((row) => row.id.equals(id))).write(
      UserHistoriesCompanion(
        isLocalOnly: const Value(true),
        remoteSyncedAt: const Value<DateTime?>(null),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> saveRemoteFavorite({
    required String userId,
    required String? placeId,
    required String? mapboxId,
    required String? name,
    required String? address,
    required double? latitude,
    required double? longitude,
    required DateTime createdAt,
    required DateTime updatedAt,
    required DateTime syncedAt,
  }) async {
    final existing = await findFavorite(
      userId: userId,
      placeId: placeId,
      mapboxId: mapboxId,
    );
    final companion = UserFavoritesCompanion(
      placeId: Value(placeId),
      mapboxId: Value(mapboxId),
      name: Value(placeId == null ? name : null),
      address: Value(placeId == null ? address : null),
      latitude: Value(placeId == null ? latitude : null),
      longitude: Value(placeId == null ? longitude : null),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: const Value<DateTime?>(null),
      remoteSyncedAt: Value(syncedAt),
      isLocalOnly: const Value(false),
    );

    if (existing != null) {
      await (update(
        userFavorites,
      )..where((row) => row.id.equals(existing.id))).write(companion);
      return;
    }

    await into(userFavorites).insert(
      UserFavoritesCompanion.insert(
        userId: userId,
        placeId: Value(placeId),
        mapboxId: Value(mapboxId),
        name: Value(placeId == null ? name : null),
        address: Value(placeId == null ? address : null),
        latitude: Value(placeId == null ? latitude : null),
        longitude: Value(placeId == null ? longitude : null),
        createdAt: Value(createdAt),
        updatedAt: Value(updatedAt),
        remoteSyncedAt: Value(syncedAt),
        isLocalOnly: const Value(false),
      ),
    );
  }

  Future<void> markRemoteFavoriteDeleted({
    required String userId,
    required String? placeId,
    required String? mapboxId,
    required DateTime deletedAt,
  }) async {
    final existing = await findFavorite(
      userId: userId,
      placeId: placeId,
      mapboxId: mapboxId,
    );
    if (existing == null) return;
    final now = DateTime.now().toUtc();
    await (update(
      userFavorites,
    )..where((row) => row.id.equals(existing.id))).write(
      UserFavoritesCompanion(
        deletedAt: Value(deletedAt),
        remoteSyncedAt: const Value<DateTime?>(null),
        isLocalOnly: const Value(false),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> saveRemoteHistory({
    required String userId,
    required String? placeId,
    required String? mapboxId,
    required String? name,
    required String? address,
    required double? latitude,
    required double? longitude,
    required DateTime firstViewedAt,
    required DateTime lastViewedAt,
    required int viewCount,
    required DateTime updatedAt,
    required DateTime syncedAt,
  }) async {
    final existing = await findHistory(
      userId: userId,
      placeId: placeId,
      mapboxId: mapboxId,
    );
    final companion = UserHistoriesCompanion(
      placeId: Value(placeId),
      mapboxId: Value(mapboxId),
      name: Value(placeId == null ? name : null),
      address: Value(placeId == null ? address : null),
      latitude: Value(placeId == null ? latitude : null),
      longitude: Value(placeId == null ? longitude : null),
      firstViewedAt: Value(firstViewedAt),
      lastViewedAt: Value(lastViewedAt),
      viewCount: Value(viewCount),
      updatedAt: Value(updatedAt),
      deletedAt: const Value<DateTime?>(null),
      remoteSyncedAt: Value(syncedAt),
      isLocalOnly: const Value(false),
    );

    if (existing != null) {
      await (update(
        userHistories,
      )..where((row) => row.id.equals(existing.id))).write(companion);
      return;
    }

    await into(userHistories).insert(
      UserHistoriesCompanion.insert(
        userId: userId,
        placeId: Value(placeId),
        mapboxId: Value(mapboxId),
        name: Value(placeId == null ? name : null),
        address: Value(placeId == null ? address : null),
        latitude: Value(placeId == null ? latitude : null),
        longitude: Value(placeId == null ? longitude : null),
        firstViewedAt: Value(firstViewedAt),
        lastViewedAt: Value(lastViewedAt),
        viewCount: Value(viewCount),
        updatedAt: Value(updatedAt),
        remoteSyncedAt: Value(syncedAt),
        isLocalOnly: const Value(false),
      ),
    );
  }

  Future<void> markRemoteHistoryDeleted({
    required String userId,
    required String? placeId,
    required String? mapboxId,
    required DateTime deletedAt,
  }) async {
    final existing = await findHistory(
      userId: userId,
      placeId: placeId,
      mapboxId: mapboxId,
    );
    if (existing == null) return;
    final now = DateTime.now().toUtc();
    await (update(
      userHistories,
    )..where((row) => row.id.equals(existing.id))).write(
      UserHistoriesCompanion(
        deletedAt: Value(deletedAt),
        remoteSyncedAt: const Value<DateTime?>(null),
        isLocalOnly: const Value(false),
        updatedAt: Value(now),
      ),
    );
  }
}
