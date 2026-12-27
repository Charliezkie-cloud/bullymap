// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_history_dao.dart';

// ignore_for_file: type=lint
mixin _$UserHistoryDaoMixin on DatabaseAccessor<AppDatabase> {
  $UserHistoriesTable get userHistories => attachedDatabase.userHistories;
  $PlacesTable get places => attachedDatabase.places;
  UserHistoryDaoManager get managers => UserHistoryDaoManager(this);
}

class UserHistoryDaoManager {
  final _$UserHistoryDaoMixin _db;
  UserHistoryDaoManager(this._db);
  $$UserHistoriesTableTableManager get userHistories =>
      $$UserHistoriesTableTableManager(_db.attachedDatabase, _db.userHistories);
  $$PlacesTableTableManager get places =>
      $$PlacesTableTableManager(_db.attachedDatabase, _db.places);
}
