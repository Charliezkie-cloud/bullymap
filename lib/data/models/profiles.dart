import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

@DataClassName('ProfileRow')
@TableIndex(name: 'idx_profiles_email', columns: {#email}, unique: true)
class Profiles extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v7())();
  TextColumn get firstName => text().withLength(min: 1, max: 100)();
  TextColumn get middleName => text().nullable().withLength(max: 100)();
  TextColumn get lastName => text().withLength(min: 1, max: 100)();
  TextColumn get suffix => text().nullable().withLength(max: 20)();
  DateTimeColumn get birthDate => dateTime().nullable()();
  TextColumn get email => text().withLength(min: 3, max: 254)();
  TextColumn get phone => text().nullable().withLength(max: 30)();
  TextColumn get location => text().nullable().withLength(max: 255)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
