import 'package:drift/drift.dart';

@DataClassName('CategoryRow')
@TableIndex(
  name: 'idx_categories_active_sort',
  columns: {#isActive, #sortOrder},
)
class Categories extends Table {
  @override
  String get tableName => 'Categories';

  TextColumn get code => text().withLength(min: 1, max: 50)();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get iconKey => text().nullable().withLength(max: 50)();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {code};
}
