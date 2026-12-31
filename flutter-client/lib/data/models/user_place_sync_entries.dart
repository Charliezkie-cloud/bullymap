import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'enums/user_place_sync_operation.dart';

@DataClassName('UserPlaceSyncEntryRow')
@TableIndex(
  name: 'idx_user_place_sync_order',
  columns: {#localUserId, #priority, #sortAt},
)
@TableIndex(
  name: 'idx_user_place_sync_target',
  columns: {#localUserId, #placePublicId, #mapboxId},
)
class UserPlaceSyncEntries extends Table {
  @override
  String get tableName => 'UserPlaceSyncEntries';

  TextColumn get id => text().clientDefault(() => const Uuid().v7())();
  TextColumn get localUserId => text()();
  TextColumn get serverUserId => text()();
  TextColumn get operation => textEnum<UserPlaceSyncOperation>()();
  TextColumn get placePublicId => text().nullable()();
  TextColumn get mapboxId => text().nullable().withLength(max: 255)();
  TextColumn get placeName => text().nullable().withLength(max: 100)();
  TextColumn get placeAddress => text().nullable().withLength(max: 255)();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  IntColumn get priority => integer().withDefault(const Constant(1))();
  DateTimeColumn get sortAt => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK ((place_public_id IS NOT NULL AND mapbox_id IS NULL AND '
        'place_name IS NULL AND place_address IS NULL AND latitude IS NULL '
        'AND longitude IS NULL) OR (place_public_id IS NULL AND '
        'mapbox_id IS NOT NULL AND length(trim(mapbox_id)) > 0 AND '
        'place_name IS NOT NULL AND length(trim(place_name)) > 0 AND '
        'latitude IS NOT NULL AND longitude IS NOT NULL))',
    'CHECK (latitude IS NULL OR (latitude BETWEEN -90 AND 90))',
    'CHECK (longitude IS NULL OR (longitude BETWEEN -180 AND 180))',
  ];
}
