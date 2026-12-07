// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'custom_location_dao.dart';

// ignore_for_file: type=lint
mixin _$CustomLocationDaoMixin on DatabaseAccessor<AppDatabase> {
  $CustomLocationsTable get customLocations => attachedDatabase.customLocations;
  CustomLocationDaoManager get managers => CustomLocationDaoManager(this);
}

class CustomLocationDaoManager {
  final _$CustomLocationDaoMixin _db;
  CustomLocationDaoManager(this._db);
  $$CustomLocationsTableTableManager get customLocations =>
      $$CustomLocationsTableTableManager(
        _db.attachedDatabase,
        _db.customLocations,
      );
}
