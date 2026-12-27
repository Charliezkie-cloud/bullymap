import 'package:drift/drift.dart';

@DataClassName('UserFavoriteRow')
@TableIndex(
  name: 'idx_user_favorites_user_created',
  columns: {#userId, #createdAt},
)
@TableIndex(name: 'idx_user_favorites_place', columns: {#placeId})
class UserFavorites extends Table {
  @override
  String get tableName => 'UserFavorites';

  TextColumn get userId => text()();
  TextColumn get placeId => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {userId, placeId};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (user_id) REFERENCES "Users" ("id") ON DELETE CASCADE',
    'FOREIGN KEY (place_id) REFERENCES "Places" ("id")',
  ];
}
