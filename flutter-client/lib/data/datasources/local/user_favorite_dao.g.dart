// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_favorite_dao.dart';

// ignore_for_file: type=lint
mixin _$UserFavoriteDaoMixin on DatabaseAccessor<AppDatabase> {
  $UserFavoritesTable get userFavorites => attachedDatabase.userFavorites;
  $PlacesTable get places => attachedDatabase.places;
  UserFavoriteDaoManager get managers => UserFavoriteDaoManager(this);
}

class UserFavoriteDaoManager {
  final _$UserFavoriteDaoMixin _db;
  UserFavoriteDaoManager(this._db);
  $$UserFavoritesTableTableManager get userFavorites =>
      $$UserFavoritesTableTableManager(_db.attachedDatabase, _db.userFavorites);
  $$PlacesTableTableManager get places =>
      $$PlacesTableTableManager(_db.attachedDatabase, _db.places);
}
