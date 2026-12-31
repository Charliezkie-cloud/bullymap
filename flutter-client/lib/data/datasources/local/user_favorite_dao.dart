import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/place_source.dart';
import 'package:bullymap/data/models/places.dart';
import 'package:bullymap/data/models/user_favorites.dart';
import 'package:drift/drift.dart';

part 'user_favorite_dao.g.dart';

@DriftAccessor(tables: [UserFavorites, Places])
class UserFavoriteDao extends DatabaseAccessor<AppDatabase>
    with _$UserFavoriteDaoMixin {
  UserFavoriteDao(super.db);

  Stream<List<({UserFavoriteRow favorite, PlaceRow? place})>> watchForUser(
    String userId, {
    int? limit,
  }) {
    final query =
        select(userFavorites).join([
            leftOuterJoin(
              places,
              places.id.equalsExp(userFavorites.placeId) &
                  places.deletedAt.isNull(),
            ),
          ])
          ..where(
            userFavorites.userId.equals(userId) &
                userFavorites.deletedAt.isNull() &
                (userFavorites.placeId.isNull() | places.id.isNotNull()),
          )
          ..orderBy([OrderingTerm.desc(userFavorites.createdAt)]);
    if (limit != null) query.limit(limit);

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => (
              favorite: row.readTable(userFavorites),
              place: row.readTableOrNull(places),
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

  Future<bool> isFavoriteByMapbox(String userId, String mapboxId) async {
    final row =
        await (select(userFavorites)..where(
              (favorite) =>
                  favorite.userId.equals(userId) &
                  favorite.mapboxId.equals(mapboxId) &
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
    final snapshot =
        await (select(userFavorites)..where(
              (favorite) =>
                  favorite.userId.equals(userId) &
                  favorite.placeId.isNull() &
                  favorite.deletedAt.isNull() &
                  favorite.latitude.equals(latitude) &
                  favorite.longitude.equals(longitude),
            ))
            .getSingleOrNull();
    if (snapshot != null) return true;

    final placeQuery =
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
    return (await placeQuery.get()).isNotEmpty;
  }

  Future<UserFavoriteRow?> findActiveByMapbox(String userId, String mapboxId) {
    return (select(userFavorites)..where(
          (favorite) =>
              favorite.userId.equals(userId) &
              favorite.mapboxId.equals(mapboxId) &
              favorite.deletedAt.isNull(),
        ))
        .getSingleOrNull();
  }

  Future<UserFavoriteRow?> findActiveById(String userId, String id) {
    return (select(userFavorites)..where(
          (favorite) =>
              favorite.userId.equals(userId) &
              favorite.id.equals(id) &
              favorite.deletedAt.isNull(),
        ))
        .getSingleOrNull();
  }

  Future<UserFavoriteRow?> findActiveLegacyPlaceAtCoordinates(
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
                userFavorites.mapboxId.isNull() &
                userFavorites.deletedAt.isNull() &
                places.deletedAt.isNull() &
                places.source.equalsValue(PlaceSource.mapbox) &
                places.latitude.equals(latitude) &
                places.longitude.equals(longitude),
          )
          ..limit(1);
    final row = await query.getSingleOrNull();
    return row?.readTable(userFavorites);
  }

  Future<bool> toggle(
    String userId,
    String placeId, {
    DateTime? timestamp,
  }) async {
    return (await toggleSaved(userId, placeId, timestamp: timestamp))
        .isFavorite;
  }

  Future<({UserFavoriteRow row, bool isFavorite})> toggleSaved(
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

    UserFavoriteRow row;
    if (existing == null) {
      await into(userFavorites).insert(
        UserFavoritesCompanion.insert(
          userId: userId,
          placeId: Value(placeId),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      row = await _readByPlace(userId, placeId);
      return (row: row, isFavorite: true);
    }

    if (existing.deletedAt != null) {
      await (update(
        userFavorites,
      )..where((favorite) => favorite.id.equals(existing.id))).write(
        UserFavoritesCompanion(
          deletedAt: const Value(null),
          updatedAt: Value(now),
        ),
      );
      row = await _readById(existing.id);
      return (row: row, isFavorite: true);
    }

    await (update(
      userFavorites,
    )..where((favorite) => favorite.id.equals(existing.id))).write(
      UserFavoritesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    row = await _readById(existing.id);
    return (row: row, isFavorite: false);
  }

  Future<bool> toggleMapbox(
    String userId,
    String mapboxId, {
    required String name,
    required double latitude,
    required double longitude,
    String? address,
    DateTime? timestamp,
  }) async {
    return (await toggleMapboxSaved(
      userId,
      mapboxId,
      name: name,
      latitude: latitude,
      longitude: longitude,
      address: address,
      timestamp: timestamp,
    )).isFavorite;
  }

  Future<({UserFavoriteRow row, bool isFavorite})> toggleMapboxSaved(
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
        await (select(userFavorites)..where(
              (favorite) =>
                  favorite.userId.equals(userId) &
                  favorite.mapboxId.equals(mapboxId),
            ))
            .getSingleOrNull();

    UserFavoriteRow row;
    if (existing == null) {
      await into(userFavorites).insert(
        UserFavoritesCompanion.insert(
          userId: userId,
          mapboxId: Value(mapboxId),
          name: Value(name),
          address: Value(address),
          latitude: Value(latitude),
          longitude: Value(longitude),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      row = await _readByMapbox(userId, mapboxId);
      return (row: row, isFavorite: true);
    }

    if (existing.deletedAt != null) {
      await (update(
        userFavorites,
      )..where((favorite) => favorite.id.equals(existing.id))).write(
        UserFavoritesCompanion(
          name: Value(name),
          address: Value(address),
          latitude: Value(latitude),
          longitude: Value(longitude),
          deletedAt: const Value(null),
          updatedAt: Value(now),
        ),
      );
      row = await _readById(existing.id);
      return (row: row, isFavorite: true);
    }

    await (update(
      userFavorites,
    )..where((favorite) => favorite.id.equals(existing.id))).write(
      UserFavoritesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    row = await _readById(existing.id);
    return (row: row, isFavorite: false);
  }

  Future<UserFavoriteRow> _readById(String id) {
    return (select(userFavorites)..where((row) => row.id.equals(id)))
        .getSingle();
  }

  Future<UserFavoriteRow> _readByPlace(String userId, String placeId) {
    return (select(userFavorites)..where(
          (row) =>
              row.userId.equals(userId) & row.placeId.equals(placeId),
        ))
        .getSingle();
  }

  Future<UserFavoriteRow> _readByMapbox(String userId, String mapboxId) {
    return (select(userFavorites)..where(
          (row) => row.userId.equals(userId) & row.mapboxId.equals(mapboxId),
        ))
        .getSingle();
  }

  Future<void> removeById(
    String userId,
    String id, {
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now().toUtc();
    await (update(userFavorites)..where(
          (favorite) =>
              favorite.userId.equals(userId) &
              favorite.id.equals(id) &
              favorite.deletedAt.isNull(),
        ))
        .write(
          UserFavoritesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
        );
  }
}
