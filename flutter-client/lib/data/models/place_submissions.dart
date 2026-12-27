import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'enums/place_submission_status.dart';

@DataClassName('PlaceSubmissionRow')
@TableIndex(
  name: 'idx_place_submissions_public_id',
  columns: {#publicId},
  unique: true,
)
@TableIndex(name: 'idx_place_submissions_place', columns: {#placeId})
@TableIndex(
  name: 'idx_place_submissions_submitter',
  columns: {#submittedByUserId},
)
@TableIndex(
  name: 'idx_place_submissions_review_queue',
  columns: {#status, #createdAt},
)
class PlaceSubmissions extends Table {
  @override
  String get tableName => 'PlaceSubmissions';

  TextColumn get id => text().clientDefault(() => const Uuid().v7())();
  TextColumn get publicId => text().nullable()();
  TextColumn get placeId => text().nullable()();
  BoolColumn get isNewListing => boolean().withDefault(const Constant(false))();
  TextColumn get submittedByUserId => text()();
  TextColumn get reviewedByUserId => text().nullable()();
  TextColumn get categoryCode => text()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get logoUrl => text().nullable()();
  TextColumn get address => text().nullable().withLength(max: 255)();
  TextColumn get phone => text().nullable().withLength(max: 20)();
  TextColumn get email => text().nullable().withLength(max: 254)();
  TextColumn get status => textEnum<PlaceSubmissionStatus>()();
  DateTimeColumn get reviewedAt => dateTime().nullable()();
  TextColumn get rejectionReason => text().nullable().withLength(max: 1000)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (place_id) REFERENCES "Places" ("id")',
    'FOREIGN KEY (submitted_by_user_id) REFERENCES "Users" ("id")',
    'FOREIGN KEY (reviewed_by_user_id) REFERENCES "Users" ("id")',
    'FOREIGN KEY (category_code) REFERENCES "Categories" ("code")',
  ];
}
