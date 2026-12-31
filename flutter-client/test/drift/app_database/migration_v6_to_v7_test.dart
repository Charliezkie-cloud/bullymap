import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';
import 'generated/schema_v6.dart' as v6;
import 'generated/schema_v7.dart' as v7;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test(
    'migration from v6 to v7 keeps saved targets and sets sync defaults',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 6,
        newVersion: 7,
        createOld: v6.DatabaseAtV6.new,
        createNew: v7.DatabaseAtV7.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch.insertAll(oldDb.users, [
            const v6.UsersData(
              id: 'user-1',
              email: 'juan@example.com',
              role: 'member',
              createdAt: '2026-01-01T00:00:00.000Z',
              updatedAt: '2026-01-01T00:00:00.000Z',
            ),
          ]);
          batch.insertAll(oldDb.userFavorites, [
            const v6.UserFavoritesData(
              id: 'favorite-1',
              userId: 'user-1',
              mapboxId: 'mbx-1',
              name: 'Mango Eatery',
              latitude: 10.3157,
              longitude: 123.8854,
              createdAt: '2026-01-02T00:00:00.000Z',
              updatedAt: '2026-01-03T00:00:00.000Z',
            ),
          ]);
          batch.insertAll(oldDb.userHistories, [
            const v6.UserHistoriesData(
              id: 'history-1',
              userId: 'user-1',
              mapboxId: 'mbx-1',
              name: 'Mango Eatery',
              latitude: 10.3157,
              longitude: 123.8854,
              firstViewedAt: '2026-01-05T00:00:00.000Z',
              lastViewedAt: '2026-01-06T00:00:00.000Z',
              viewCount: 3,
              updatedAt: '2026-01-06T00:00:00.000Z',
            ),
          ]);
        },
        validateItems: (newDb) async {
          final favorite = await newDb.select(newDb.userFavorites).getSingle();
          expect(favorite.id, 'favorite-1');
          expect(favorite.userId, 'user-1');
          expect(favorite.deletedAt, isNull);
          expect(favorite.remoteSyncedAt, isNull);
          expect(favorite.isLocalOnly, 0);

          final history = await newDb.select(newDb.userHistories).getSingle();
          expect(history.id, 'history-1');
          expect(history.userId, 'user-1');
          expect(history.viewCount, 3);
          expect(history.remoteSyncedAt, isNull);
          expect(history.isLocalOnly, 0);
        },
      );
    },
  );
}
