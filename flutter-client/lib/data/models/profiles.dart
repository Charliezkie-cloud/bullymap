import 'package:drift/drift.dart';

@DataClassName('ProfileRow')
@TableIndex(name: 'idx_profiles_updated_at', columns: {#updatedAt})
class Profiles extends Table {
  @override
  String get tableName => 'Profiles';

  TextColumn get userId => text()();
  TextColumn get firstName => text().withLength(min: 1, max: 100)();
  TextColumn get middleName => text().nullable().withLength(max: 100)();
  TextColumn get lastName => text().withLength(min: 1, max: 100)();
  TextColumn get suffix => text().nullable().withLength(max: 20)();
  DateTimeColumn get birthDate => dateTime().nullable()();
  TextColumn get phone => text().nullable().withLength(max: 20)();
  TextColumn get location => text().nullable().withLength(max: 255)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {userId};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (user_id) REFERENCES "Users" ("id") ON DELETE CASCADE',
  ];
}
