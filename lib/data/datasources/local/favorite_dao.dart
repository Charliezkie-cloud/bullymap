import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/favorites.dart';
import 'package:drift/drift.dart';

part 'favorite_dao.g.dart';

@DriftAccessor(tables: [Favorites])
class FavoriteDao extends DatabaseAccessor<AppDatabase>
    with _$FavoriteDaoMixin {
  FavoriteDao(super.db);

  Stream<List<FavoriteRow>> watchAll({int? limit = 5}) {
    final query = select(favorites)
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]);
    if (limit != null) query.limit(limit);
    return query.watch();
  }

  Future<FavoriteRow?> findByCoordinates(double latitude, double longitude) {
    return (select(favorites)..where(
          (tbl) =>
              tbl.latitude.equals(latitude) & tbl.longitude.equals(longitude),
        ))
        .getSingleOrNull();
  }

  Future<int> insert(FavoritesCompanion row) => into(favorites).insert(row);

  Future<int> deleteById(String id) {
    return (delete(favorites)..where((tbl) => tbl.id.equals(id))).go();
  }

  Future<bool> toggle(FavoritesCompanion row) {
    return transaction(() async {
      final existing = await findByCoordinates(
        row.latitude.value,
        row.longitude.value,
      );

      if (existing != null) {
        await deleteById(existing.id);
        return false;
      }

      await into(favorites).insert(row);
      return true;
    });
  }
}
