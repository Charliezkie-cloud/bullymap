import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class InvestorLocations extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get logoUrl => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get phone => text().nullable()();
  BoolColumn get isInvestor => boolean().withDefault(const Constant(true))();
}

@DriftDatabase(tables: [InvestorLocations])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'bullymap_db');
  }

  Future<List<InvestorLocation>> getLocationsByCategory(String category) {
    return (select(investorLocations)..where((tbl) => tbl.category.equals(category))).get();
  }

  Future<List<InvestorLocation>> getAllLocations() {
    return select(investorLocations).get();
  }

  Future<int> insertLocation(InvestorLocationsCompanion location) {
    return into(investorLocations).insert(location);
  }
}
