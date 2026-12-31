// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_place_sync_dao.dart';

// ignore_for_file: type=lint
mixin _$UserPlaceSyncDaoMixin on DatabaseAccessor<AppDatabase> {
  $UserPlaceSyncEntriesTable get userPlaceSyncEntries =>
      attachedDatabase.userPlaceSyncEntries;
  $UserFavoritesTable get userFavorites => attachedDatabase.userFavorites;
  $UserHistoriesTable get userHistories => attachedDatabase.userHistories;
  UserPlaceSyncDaoManager get managers => UserPlaceSyncDaoManager(this);
}

class UserPlaceSyncDaoManager {
  final _$UserPlaceSyncDaoMixin _db;
  UserPlaceSyncDaoManager(this._db);
  $$UserPlaceSyncEntriesTableTableManager get userPlaceSyncEntries =>
      $$UserPlaceSyncEntriesTableTableManager(
        _db.attachedDatabase,
        _db.userPlaceSyncEntries,
      );
  $$UserFavoritesTableTableManager get userFavorites =>
      $$UserFavoritesTableTableManager(_db.attachedDatabase, _db.userFavorites);
  $$UserHistoriesTableTableManager get userHistories =>
      $$UserHistoriesTableTableManager(_db.attachedDatabase, _db.userHistories);
}
