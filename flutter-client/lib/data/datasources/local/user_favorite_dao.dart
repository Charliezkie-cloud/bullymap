import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/places.dart';
import 'package:bullymap/data/models/user_favorites.dart';
import 'package:drift/drift.dart';

part 'user_favorite_dao.g.dart';

@DriftAccessor(tables: [UserFavorites, Places])
class UserFavoriteDao extends DatabaseAccessor<AppDatabase>
    with _$UserFavoriteDaoMixin {
  UserFavoriteDao(super.db);

  Stream<List<({UserFavoriteRow favorite, PlaceRow place})>> watchForUser(
    String userId, {
    int? limit,
  }) {
    final query =
        select(userFavorites).join([
            innerJoin(places, places.id.equalsExp(userFavorites.placeId)),
          ])
          ..where(
            userFavorites.userId.equals(userId) &
                userFavorites.deletedAt.isNull() &
                places.deletedAt.isNull(),
          )
          ..orderBy([OrderingTerm.desc(userFavorites.createdAt)]);
    if (limit != null) query.limit(limit);

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => (
              favorite: row.readTable(userFavorites),
              place: row.readTable(places),
            ),
          )
          .toList(),
    );
  }

  Future<bool> isFavorite(String userId, String placeId) async {
    final row =
        await (select(userFavorites)..where(
              (favorite) =>
                  favorite.userId.equals(userId) &
                  favorite.placeId.equals(placeId) &
                  favorite.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    return row != null;
  }

  Future<bool> isFavoriteAtCoordinates(
    String userId,
    double latitude,
    double longitude,
  ) async {
    final query =
        select(userFavorites).join([
            innerJoin(places, places.id.equalsExp(userFavorites.placeId)),
          ])
          ..where(
            userFavorites.userId.equals(userId) &
                userFavorites.deletedAt.isNull() &
                places.deletedAt.isNull() &
                places.latitude.equals(latitude) &
                places.longitude.equals(longitude),
          )
          ..limit(1);
    return (await query.get()).isNotEmpty;
  }

  Future<bool> toggle(
    String userId,
    String placeId, {
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now().toUtc();
    final existing =
        await (select(userFavorites)..where(
              (favorite) =>
                  favorite.userId.equals(userId) &
                  favorite.placeId.equals(placeId),
            ))
            .getSingleOrNull();

    if (existing == null) {
      await into(userFavorites).insert(
        UserFavoritesCompanion.insert(
          userId: userId,
          placeId: placeId,
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      return true;
    }

    if (existing.deletedAt != null) {
      await (update(userFavorites)..where(
            (favorite) =>
                favorite.userId.equals(userId) &
                favorite.placeId.equals(placeId),
          ))
          .write(
            UserFavoritesCompanion(
              deletedAt: const Value(null),
              updatedAt: Value(now),
            ),
          );
      return true;
    }

    await (update(userFavorites)..where(
          (favorite) =>
              favorite.userId.equals(userId) & favorite.placeId.equals(placeId),
        ))
        .write(
          UserFavoritesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
        );
    return false;
  }

  Future<void> remove(
    String userId,
    String placeId, {
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now().toUtc();
    await (update(userFavorites)..where(
          (favorite) =>
              favorite.userId.equals(userId) &
              favorite.placeId.equals(placeId) &
              favorite.deletedAt.isNull(),
        ))
        .write(
          UserFavoritesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
        );
  }
}
