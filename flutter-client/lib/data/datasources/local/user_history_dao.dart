import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/place_source.dart';
import 'package:bullymap/data/models/places.dart';
import 'package:bullymap/data/models/user_histories.dart';
import 'package:drift/drift.dart';

part 'user_history_dao.g.dart';

@DriftAccessor(tables: [UserHistories, Places])
class UserHistoryDao extends DatabaseAccessor<AppDatabase>
    with _$UserHistoryDaoMixin {
  UserHistoryDao(super.db);

  Stream<List<({UserHistoryRow history, PlaceRow? place})>> watchForUser(
    String userId, {
    int? limit,
  }) {
    final query =
        select(userHistories).join([
            leftOuterJoin(
              places,
              places.id.equalsExp(userHistories.placeId) &
                  places.deletedAt.isNull(),
            ),
          ])
          ..where(
            userHistories.userId.equals(userId) &
                userHistories.deletedAt.isNull() &
                (userHistories.placeId.isNull() | places.id.isNotNull()),
          )
          ..orderBy([OrderingTerm.desc(userHistories.lastViewedAt)]);
    if (limit != null) query.limit(limit);

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => (
              history: row.readTable(userHistories),
              place: row.readTableOrNull(places),
            ),
          )
          .toList(),
    );
  }

  Future<UserHistoryRow?> findActiveByMapbox(String userId, String mapboxId) {
    return (select(userHistories)..where(
          (history) =>
              history.userId.equals(userId) &
              history.mapboxId.equals(mapboxId) &
              history.deletedAt.isNull(),
        ))
        .getSingleOrNull();
  }

  Future<UserHistoryRow?> findActiveById(String userId, String id) {
    return (select(userHistories)..where(
          (history) =>
              history.userId.equals(userId) &
              history.id.equals(id) &
              history.deletedAt.isNull(),
        ))
        .getSingleOrNull();
  }

  Future<void> removeById(
    String userId,
    String id, {
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now().toUtc();
    await (update(userHistories)..where(
          (history) =>
              history.userId.equals(userId) &
              history.id.equals(id) &
              history.deletedAt.isNull(),
        ))
        .write(
          UserHistoriesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
        );
  }

  Future<UserHistoryRow?> findActiveLegacyPlaceAtCoordinates(
    String userId,
    double latitude,
    double longitude,
  ) async {
    final query =
        select(userHistories).join([
            innerJoin(places, places.id.equalsExp(userHistories.placeId)),
          ])
          ..where(
            userHistories.userId.equals(userId) &
                userHistories.mapboxId.isNull() &
                userHistories.deletedAt.isNull() &
                places.deletedAt.isNull() &
                places.source.equalsValue(PlaceSource.mapbox) &
                places.latitude.equals(latitude) &
                places.longitude.equals(longitude),
          )
          ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.readTable(userHistories);
  }

  Future<void> recordView(
    String userId,
    String placeId, {
    DateTime? timestamp,
  }) async {
    await recordViewSaved(userId, placeId, timestamp: timestamp);
  }

  Future<UserHistoryRow> recordViewSaved(
    String userId,
    String placeId, {
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now().toUtc();
    final existing =
        await (select(userHistories)..where(
              (history) =>
                  history.userId.equals(userId) &
                  history.placeId.equals(placeId),
            ))
            .getSingleOrNull();

    if (existing == null) {
      await into(userHistories).insert(
        UserHistoriesCompanion.insert(
          userId: userId,
          placeId: Value(placeId),
          firstViewedAt: Value(now),
          lastViewedAt: Value(now),
          updatedAt: Value(now),
          viewCount: const Value(1),
        ),
      );
      return _readByPlace(userId, placeId);
    }

    if (existing.deletedAt != null) {
      await (update(
        userHistories,
      )..where((history) => history.id.equals(existing.id))).write(
        UserHistoriesCompanion(
          firstViewedAt: Value(now),
          lastViewedAt: Value(now),
          viewCount: const Value(1),
          updatedAt: Value(now),
          deletedAt: const Value<DateTime?>(null),
        ),
      );
      return _readById(existing.id);
    }

    await (update(
      userHistories,
    )..where((history) => history.id.equals(existing.id))).write(
      UserHistoriesCompanion(
        lastViewedAt: Value(now),
        viewCount: Value(existing.viewCount + 1),
        updatedAt: Value(now),
      ),
    );
    return _readById(existing.id);
  }

  Future<void> recordMapboxView(
    String userId,
    String mapboxId, {
    required String name,
    required double latitude,
    required double longitude,
    String? address,
    DateTime? timestamp,
  }) async {
    await recordMapboxViewSaved(
      userId,
      mapboxId,
      name: name,
      latitude: latitude,
      longitude: longitude,
      address: address,
      timestamp: timestamp,
    );
  }

  Future<UserHistoryRow> recordMapboxViewSaved(
    String userId,
    String mapboxId, {
    required String name,
    required double latitude,
    required double longitude,
    String? address,
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now().toUtc();
    final existing =
        await (select(userHistories)..where(
              (history) =>
                  history.userId.equals(userId) &
                  history.mapboxId.equals(mapboxId),
            ))
            .getSingleOrNull();

    if (existing == null) {
      await into(userHistories).insert(
        UserHistoriesCompanion.insert(
          userId: userId,
          mapboxId: Value(mapboxId),
          name: Value(name),
          address: Value(address),
          latitude: Value(latitude),
          longitude: Value(longitude),
          firstViewedAt: Value(now),
          lastViewedAt: Value(now),
          updatedAt: Value(now),
          viewCount: const Value(1),
        ),
      );
      return _readByMapbox(userId, mapboxId);
    }

    if (existing.deletedAt != null) {
      await (update(
        userHistories,
      )..where((history) => history.id.equals(existing.id))).write(
        UserHistoriesCompanion(
          name: Value(name),
          address: Value(address),
          latitude: Value(latitude),
          longitude: Value(longitude),
          firstViewedAt: Value(now),
          lastViewedAt: Value(now),
          viewCount: const Value(1),
          updatedAt: Value(now),
          deletedAt: const Value<DateTime?>(null),
        ),
      );
      return _readById(existing.id);
    }

    await (update(
      userHistories,
    )..where((history) => history.id.equals(existing.id))).write(
      UserHistoriesCompanion(
        name: Value(name),
        address: Value(address),
        latitude: Value(latitude),
        longitude: Value(longitude),
        lastViewedAt: Value(now),
        viewCount: Value(existing.viewCount + 1),
        updatedAt: Value(now),
      ),
    );
    return _readById(existing.id);
  }

  Future<UserHistoryRow> _readById(String id) {
    return (select(userHistories)..where((row) => row.id.equals(id)))
        .getSingle();
  }

  Future<UserHistoryRow> _readByPlace(String userId, String placeId) {
    return (select(userHistories)..where(
          (row) => row.userId.equals(userId) & row.placeId.equals(placeId),
        ))
        .getSingle();
  }

  Future<UserHistoryRow> _readByMapbox(String userId, String mapboxId) {
    return (select(userHistories)..where(
          (row) => row.userId.equals(userId) & row.mapboxId.equals(mapboxId),
        ))
        .getSingle();
  }
}
