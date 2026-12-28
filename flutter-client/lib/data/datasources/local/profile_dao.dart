import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profiles.dart';
import 'package:bullymap/data/models/users.dart';
import 'package:drift/drift.dart';

part 'profile_dao.g.dart';

typedef ProfileWithUser = ({ProfileRow profile, UserRow user});

@DriftAccessor(tables: [Users, Profiles])
class ProfileDao extends DatabaseAccessor<AppDatabase> with _$ProfileDaoMixin {
  ProfileDao(super.db);

  Future<ProfileWithUser?> getLatest() async {
    final query =
        select(profiles)
            .join([innerJoin(users, users.id.equalsExp(profiles.userId))])
          ..orderBy([OrderingTerm.desc(profiles.updatedAt)])
          ..limit(1);

    final row = await query.getSingleOrNull();
    if (row == null) return null;

    return (profile: row.readTable(profiles), user: row.readTable(users));
  }

  Future<UserRow?> getCurrentUser() async {
    return (await getLatest())?.user;
  }

  Future<void> insertProfile({
    required UsersCompanion user,
    required ProfilesCompanion profile,
  }) {
    return transaction(() async {
      await into(users).insert(user);
      await into(profiles).insert(profile);
    });
  }

  Future<void> updateProfile({
    required String userId,
    required UsersCompanion user,
    required ProfilesCompanion profile,
  }) {
    return transaction(() async {
      await (update(users)..where((row) => row.id.equals(userId))).write(user);
      await (update(
        profiles,
      )..where((row) => row.userId.equals(userId))).write(profile);
    });
  }

  Future<void> deleteProfile(String userId) {
    return (delete(users)..where((row) => row.id.equals(userId))).go();
  }
}
