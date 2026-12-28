import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/place_submission_status.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ProfileRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = ProfileRepository(db.profileDao);
  });

  tearDown(() => db.close());

  test(
    'clearLocalAccountData removes account data and keeps anonymous places',
    () async {
      final saved = await repository.saveProfile(
        const Profile(
          firstName: 'Juan',
          lastName: 'Dela Cruz',
          email: 'juan@example.com',
        ),
      );
      final userId = saved.id!;

      await db.placeDao.insertLocalPlace(
        name: 'Owned place',
        category: 'Restaurants',
        latitude: 10.1,
        longitude: 123.1,
        email: 'owner@example.com',
        ownerUserId: userId,
      );
      await db.placeDao.insertLocalPlace(
        name: 'Anonymous place',
        category: 'Restaurants',
        latitude: 10.2,
        longitude: 123.2,
        email: 'anonymous@example.com',
      );

      final places = await db.select(db.places).get();
      final ownedPlace = places.singleWhere(
        (place) => place.name == 'Owned place',
      );

      await db.userFavoriteDao.toggle(userId, ownedPlace.id);
      await db.userHistoryDao.recordView(userId, ownedPlace.id);
      await db
          .into(db.placeSubmissions)
          .insert(
            PlaceSubmissionsCompanion.insert(
              placeId: Value(ownedPlace.id),
              submittedByUserId: userId,
              categoryCode: 'RESTAURANTS',
              name: 'Owned submission',
              latitude: 10.3,
              longitude: 123.3,
              status: PlaceSubmissionStatus.pending,
            ),
          );

      await repository.clearLocalAccountData();

      expect(await db.select(db.users).get(), isEmpty);
      expect(await db.select(db.profiles).get(), isEmpty);
      expect(await db.select(db.userFavorites).get(), isEmpty);
      expect(await db.select(db.userHistories).get(), isEmpty);
      expect(await db.select(db.placeSubmissions).get(), isEmpty);
      expect(await repository.getProfile(), isNull);
      expect((await db.select(db.places).get()).map((place) => place.name), [
        'Anonymous place',
      ]);
    },
  );
}
