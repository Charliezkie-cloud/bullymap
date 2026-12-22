import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

@DataClassName('FavoriteRow')
@TableIndex(
  name: 'idx_favorites_place',
  columns: {#latitude, #longitude},
  unique: true,
)
@TableIndex(name: 'idx_favorites_created', columns: {#createdAt})
class Favorites extends Table {
  @override
  String get tableName => 'favorites';

  TextColumn get id => text().clientDefault(() => const Uuid().v7())();
  TextColumn get name => text()();
  TextColumn get address => text().nullable()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get logoUrl => text().nullable()();
  BoolColumn get isCustomLocation =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
