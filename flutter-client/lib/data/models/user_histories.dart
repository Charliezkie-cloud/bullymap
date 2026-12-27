import 'package:drift/drift.dart';

@DataClassName('UserHistoryRow')
@TableIndex(
  name: 'idx_user_histories_user_last_viewed',
  columns: {#userId, #lastViewedAt},
)
@TableIndex(name: 'idx_user_histories_place', columns: {#placeId})
class UserHistories extends Table {
  @override
  String get tableName => 'UserHistories';

  TextColumn get userId => text()();
  TextColumn get placeId => text()();
  DateTimeColumn get firstViewedAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastViewedAt =>
      dateTime().withDefault(currentDateAndTime)();
  IntColumn get viewCount => integer().withDefault(const Constant(1))();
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
