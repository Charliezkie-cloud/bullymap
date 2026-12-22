import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/history.dart';
import 'package:drift/drift.dart';

part 'history_dao.g.dart';

@DriftAccessor(tables: [History])
class HistoryDao extends DatabaseAccessor<AppDatabase> with _$HistoryDaoMixin {
  HistoryDao(super.db);

  Stream<List<HistoryRow>> watchRecent({int? limit = 5}) {
    final query = select(history)
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.lastVisitedAt)]);
    if (limit != null) query.limit(limit);
    return query.watch();
  }

  Future<HistoryRow?> findByCoordinates(double latitude, double longitude) {
    return (select(history)..where(
          (tbl) =>
              tbl.latitude.equals(latitude) & tbl.longitude.equals(longitude),
        ))
        .getSingleOrNull();
  }

  Future<void> recordVisit(HistoryCompanion place) {
    return transaction(() async {
      final existing = await findByCoordinates(
        place.latitude.value,
        place.longitude.value,
      );

      if (existing == null) {
        await into(history).insert(place);
        return;
      }

      await (update(
        history,
      )..where((tbl) => tbl.id.equals(existing.id))).write(place);
    });
  }
}
