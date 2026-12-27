import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'enums/user_role.dart';

@DataClassName('UserRow')
@TableIndex(name: 'idx_users_public_id', columns: {#publicId}, unique: true)
@TableIndex(name: 'idx_users_email', columns: {#email}, unique: true)
class Users extends Table {
  @override
  String get tableName => 'Users';

  TextColumn get id => text().clientDefault(() => const Uuid().v7())();
  TextColumn get publicId => text().nullable()();
  TextColumn get email => text().withLength(min: 3, max: 254)();
  TextColumn get role => textEnum<UserRole>()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
