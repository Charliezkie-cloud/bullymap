import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

@DataClassName('HistoryRow')
@TableIndex(
  name: 'idx_history_place',
  columns: {#latitude, #longitude},
  unique: true,
)
@TableIndex(name: 'idx_history_last_visited', columns: {#lastVisitedAt})
class History extends Table {
  @override
  String get tableName => 'history';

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
  DateTimeColumn get lastVisitedAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
