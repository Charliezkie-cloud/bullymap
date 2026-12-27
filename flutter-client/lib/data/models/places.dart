import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'enums/place_source.dart';

@DataClassName('PlaceRow')
@TableIndex(name: 'idx_places_public_id', columns: {#publicId}, unique: true)
@TableIndex(name: 'idx_places_owner', columns: {#ownerUserId})
@TableIndex(
  name: 'idx_places_category_source',
  columns: {#categoryCode, #source},
)
@TableIndex(name: 'idx_places_coordinates', columns: {#latitude, #longitude})
class Places extends Table {
  @override
  String get tableName => 'Places';

  TextColumn get id => text().clientDefault(() => const Uuid().v7())();
  TextColumn get publicId => text().nullable()();
  TextColumn get ownerUserId => text().nullable()();
  TextColumn get categoryCode => text().nullable()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get logoUrl => text().nullable()();
  TextColumn get address => text().nullable().withLength(max: 255)();
  TextColumn get phone => text().nullable().withLength(max: 20)();
  TextColumn get email => text().nullable().withLength(max: 254)();
  TextColumn get source => textEnum<PlaceSource>()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (owner_user_id) REFERENCES "Users" ("id")',
    'FOREIGN KEY (category_code) REFERENCES "Categories" ("code")',
  ];
}
