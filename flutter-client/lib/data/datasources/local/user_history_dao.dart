import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/places.dart';
import 'package:bullymap/data/models/user_histories.dart';
import 'package:drift/drift.dart';

part 'user_history_dao.g.dart';

@DriftAccessor(tables: [UserHistories, Places])
class UserHistoryDao extends DatabaseAccessor<AppDatabase>
    with _$UserHistoryDaoMixin {
  UserHistoryDao(super.db);

  Stream<List<({UserHistoryRow history, PlaceRow place})>> watchForUser(
    String userId, {
    int? limit,
  }) {
    final query =
        select(userHistories).join([
            innerJoin(places, places.id.equalsExp(userHistories.placeId)),
          ])
          ..where(
            userHistories.userId.equals(userId) &
                userHistories.deletedAt.isNull() &
                places.deletedAt.isNull(),
          )
          ..orderBy([OrderingTerm.desc(userHistories.lastViewedAt)]);
    if (limit != null) query.limit(limit);

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => (
              history: row.readTable(userHistories),
              place: row.readTable(places),
            ),
          )
          .toList(),
    );
  }

  Future<void> recordView(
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
          placeId: placeId,
          firstViewedAt: Value(now),
          lastViewedAt: Value(now),
          updatedAt: Value(now),
          viewCount: const Value(1),
        ),
      );
      return;
    }

    if (existing.deletedAt != null) {
      await (update(userHistories)..where(
            (history) =>
                history.userId.equals(userId) & history.placeId.equals(placeId),
          ))
          .write(
            UserHistoriesCompanion(
              firstViewedAt: Value(now),
              lastViewedAt: Value(now),
              viewCount: const Value(1),
              updatedAt: Value(now),
              deletedAt: const Value<DateTime?>(null),
            ),
          );
      return;
    }

    await (update(userHistories)..where(
          (history) =>
              history.userId.equals(userId) & history.placeId.equals(placeId),
        ))
        .write(
          UserHistoriesCompanion(
            lastViewedAt: Value(now),
            viewCount: Value(existing.viewCount + 1),
            updatedAt: Value(now),
          ),
        );
  }
}
