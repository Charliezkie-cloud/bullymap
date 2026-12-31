import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

@DataClassName('UserHistoryRow')
@TableIndex(
  name: 'idx_user_histories_user_last_viewed',
  columns: {#userId, #lastViewedAt},
)
@TableIndex(name: 'idx_user_histories_place', columns: {#placeId})
@TableIndex(
  name: 'idx_user_histories_user_place',
  columns: {#userId, #placeId},
  unique: true,
)
@TableIndex(
  name: 'idx_user_histories_user_mapbox',
  columns: {#userId, #mapboxId},
  unique: true,
)
class UserHistories extends Table {
  @override
  String get tableName => 'UserHistories';

  TextColumn get id => text().clientDefault(() => const Uuid().v7())();
  TextColumn get userId => text()();
  TextColumn get placeId => text().nullable()();
  TextColumn get mapboxId => text().nullable().withLength(max: 255)();
  TextColumn get name => text().nullable().withLength(max: 100)();
  TextColumn get address => text().nullable().withLength(max: 255)();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  DateTimeColumn get firstViewedAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastViewedAt =>
      dateTime().withDefault(currentDateAndTime)();
  IntColumn get viewCount => integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get remoteSyncedAt => dateTime().nullable()();
  BoolColumn get isLocalOnly => boolean().withDefault(const Constant(false))();
  BlobColumn get rowVersion => blob().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (user_id) REFERENCES "Users" ("id") ON DELETE CASCADE',
    'FOREIGN KEY (place_id) REFERENCES "Places" ("id")',
    'CHECK ((place_id IS NOT NULL AND mapbox_id IS NULL AND '
        'name IS NULL AND address IS NULL AND latitude IS NULL AND '
        'longitude IS NULL) OR (place_id IS NULL AND mapbox_id IS NOT NULL '
        'AND length(trim(mapbox_id)) > 0 AND name IS NOT NULL AND '
        'length(trim(name)) > 0 AND latitude IS NOT NULL AND '
        'longitude IS NOT NULL))',
    'CHECK (latitude IS NULL OR (latitude BETWEEN -90 AND 90))',
    'CHECK (longitude IS NULL OR (longitude BETWEEN -180 AND 180))',
    'CHECK (view_count >= 1)',
  ];
}
