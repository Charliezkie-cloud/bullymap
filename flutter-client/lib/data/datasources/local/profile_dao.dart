import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profiles.dart';
import 'package:drift/drift.dart';

part 'profile_dao.g.dart';

@DriftAccessor(tables: [Profiles])
class ProfileDao extends DatabaseAccessor<AppDatabase> with _$ProfileDaoMixin {
  ProfileDao(super.db);

  Future<ProfileRow?> getLatest() {
    return (select(profiles)
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<int> insert(ProfilesCompanion profile) {
    return into(profiles).insert(profile);
  }

  Future<int> updateById(String id, ProfilesCompanion profile) {
    return (update(profiles)..where((tbl) => tbl.id.equals(id))).write(profile);
  }
}
