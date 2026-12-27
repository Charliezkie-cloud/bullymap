// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place_dao.dart';

// ignore_for_file: type=lint
mixin _$PlaceDaoMixin on DatabaseAccessor<AppDatabase> {
  $PlacesTable get places => attachedDatabase.places;
  $CategoriesTable get categories => attachedDatabase.categories;
  PlaceDaoManager get managers => PlaceDaoManager(this);
}

class PlaceDaoManager {
  final _$PlaceDaoMixin _db;
  PlaceDaoManager(this._db);
  $$PlacesTableTableManager get places =>
      $$PlacesTableTableManager(_db.attachedDatabase, _db.places);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
}
