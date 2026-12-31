import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/core/network/token_store.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/profile.dart';
import 'package:bullymap/data/models/remote_favorite.dart';
import 'package:bullymap/data/models/remote_history.dart';
import 'package:bullymap/data/models/remote_place.dart';
import 'package:bullymap/data/models/user_place_sync_target.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/data/repositories/user_places_repository.dart';
import 'package:bullymap/data/services/user_places_api.dart';
import 'package:bullymap/data/services/user_places_sync_service.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_token_store.dart';

class _FakeUserPlacesApi extends UserPlacesApi {
  _FakeUserPlacesApi(this.serverUserId) : super(Dio());

  static final _now = DateTime.utc(2026, 12, 29, 12);
  final String serverUserId;
  final List<RemoteFavorite> favorites = [];
  final List<RemoteHistory> histories = [];
  final List<UserPlaceSyncTarget> savedTargets = [];
  final List<UserPlaceSyncTarget> removedTargets = [];
  final List<String> removedUserPublicIds = [];
  final List<UserPlaceSyncTarget> removedHistoryTargets = [];
  final List<String> removedHistoryUserPublicIds = [];
  final List<UserPlaceSyncTarget> recordedTargets = [];
  bool offline = false;

  @override
  Future<List<RemoteFavorite>> fetchFavorites() async {
    if (offline) throw const ApiFailure(ApiFailureKind.offline);
    return favorites;
  }

  @override
  Future<List<RemoteHistory>> fetchHistory() async {
    if (offline) throw const ApiFailure(ApiFailureKind.offline);
    return histories;
  }

  @override
  Future<RemoteFavorite> saveFavorite(UserPlaceSyncTarget target) async {
    if (offline) throw const ApiFailure(ApiFailureKind.offline);
    savedTargets.add(target);
    final place = _placeFor(target);
    final existing = favorites.indexWhere(
      (row) => row.userPublicId == serverUserId && _matches(row.place, target),
    );
    final favorite = RemoteFavorite(
      userPublicId: serverUserId,
      place: place,
      createdAt: existing == -1 ? _now : favorites[existing].createdAt,
      updatedAt: _now,
      deletedAt: null,
    );
    if (existing == -1) {
      favorites.add(favorite);
    } else {
      favorites[existing] = favorite;
    }
    return favorite;
  }

  @override
  Future<void> removeFavorite({
    required String userPublicId,
    required UserPlaceSyncTarget target,
  }) async {
    if (offline) throw const ApiFailure(ApiFailureKind.offline);
    removedTargets.add(target);
    removedUserPublicIds.add(userPublicId);
    final index = favorites.indexWhere(
      (row) =>
          row.userPublicId == serverUserId &&
          row.deletedAt == null &&
          _matches(row.place, target),
    );
    if (index == -1) throw const ApiFailure(ApiFailureKind.notFound);
    final row = favorites[index];
    favorites[index] = RemoteFavorite(
      userPublicId: row.userPublicId,
      place: row.place,
      createdAt: row.createdAt,
      updatedAt: _now,
      deletedAt: _now,
    );
  }

  @override
  Future<void> removeHistory({
    required String userPublicId,
    required UserPlaceSyncTarget target,
  }) async {
    if (offline) throw const ApiFailure(ApiFailureKind.offline);
    removedHistoryTargets.add(target);
    removedHistoryUserPublicIds.add(userPublicId);
    final index = histories.indexWhere(
      (row) =>
          row.userPublicId == serverUserId &&
          row.deletedAt == null &&
          _matches(row.place, target),
    );
    if (index == -1) throw const ApiFailure(ApiFailureKind.notFound);
    final row = histories[index];
    histories[index] = RemoteHistory(
      userPublicId: row.userPublicId,
      place: row.place,
      firstViewedAt: row.firstViewedAt,
      lastViewedAt: row.lastViewedAt,
      viewCount: row.viewCount,
      updatedAt: _now,
      deletedAt: _now,
    );
  }

  @override
  Future<RemoteHistory> recordHistory(UserPlaceSyncTarget target) async {
    if (offline) throw const ApiFailure(ApiFailureKind.offline);
    recordedTargets.add(target);
    final index = histories.indexWhere(
      (row) => row.userPublicId == serverUserId && _matches(row.place, target),
    );
    final history = index == -1
        ? RemoteHistory(
            userPublicId: serverUserId,
            place: _placeFor(target),
            firstViewedAt: _now,
            lastViewedAt: _now,
            viewCount: 1,
            updatedAt: _now,
            deletedAt: null,
          )
        : RemoteHistory(
            userPublicId: serverUserId,
            place: _placeFor(target),
            firstViewedAt: histories[index].firstViewedAt,
            lastViewedAt: _now,
            viewCount: histories[index].viewCount + 1,
            updatedAt: _now,
            deletedAt: null,
          );
    if (index == -1) {
      histories.add(history);
    } else {
      histories[index] = history;
    }
    return history;
  }

  RemotePlace _placeFor(UserPlaceSyncTarget target) {
    if (target.isPlace) {
      return RemotePlace(
        placePublicId: target.placePublicId,
        mapboxId: null,
        placeName: 'Catalog place',
        placeAddress: '1 Catalog Street',
        placeLatitude: 10.3,
        placeLongitude: 123.9,
        placePhone: null,
        placeEmail: null,
        categoryCode: 'RESTAURANTS',
        ownerUserId: null,
      );
    }
    return RemotePlace(
      placePublicId: null,
      mapboxId: target.mapboxId,
      placeName: target.placeName!,
      placeAddress: target.placeAddress,
      placeLatitude: target.latitude!,
      placeLongitude: target.longitude!,
      placePhone: null,
      placeEmail: null,
      categoryCode: null,
      ownerUserId: null,
    );
  }

  bool _matches(RemotePlace place, UserPlaceSyncTarget target) {
    return target.isPlace
        ? place.placePublicId == target.placePublicId
        : place.mapboxId == target.mapboxId;
  }
}

RemotePlace mapboxPlace(String id, {String name = 'Mango Eatery'}) {
  return RemotePlace(
    placePublicId: null,
    mapboxId: id,
    placeName: name,
    placeAddress: '123 Mango Avenue',
    placeLatitude: 10.3157,
    placeLongitude: 123.8854,
    placePhone: null,
    placeEmail: null,
    categoryCode: null,
    ownerUserId: null,
  );
}

void main() {
  late AppDatabase db;
  late AuthSession session;
  late _FakeUserPlacesApi api;
  late UserPlacesRepository repository;
  late UserPlacesSyncService sync;
  late String localUserId;
  final now = DateTime.utc(2026, 12, 29, 12);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await ProfileRepository(db.profileDao).saveProfile(
      const Profile(
        firstName: 'Juan',
        lastName: 'Dela Cruz',
        email: 'juan@example.com',
      ),
    );
    localUserId = (await db.profileDao.getCurrentUser())!.id;
    session = AuthSession(tokens: FakeTokenStore(), now: () => now);
    await session.completeSignIn(
      StoredSession(
        accessToken: 'token',
        userId: 'server-user',
        expiresAt: now.add(const Duration(hours: 1)),
      ),
    );
    api = _FakeUserPlacesApi('server-user');
    repository = UserPlacesRepository(db, authSession: session);
    sync = UserPlacesSyncService(db, api, session, now: () => now);
  });

  tearDown(() async {
    sync.dispose();
    await db.close();
  });

  Future<List<UserPlaceSyncEntryRow>> queue() {
    return db.select(db.userPlaceSyncEntries).get();
  }

  test('favorite add and remove are saved locally, then synced', () async {
    final added = await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
      mapboxId: 'mapbox-1',
    );

    expect(added, isTrue);
    expect(await queue(), hasLength(1));
    expect(api.savedTargets, isEmpty);

    await sync.syncNow();

    expect(api.savedTargets, hasLength(1));
    expect(await queue(), isEmpty);
    var favorite = await db.select(db.userFavorites).getSingle();
    expect(favorite.remoteSyncedAt, isNotNull);
    expect(favorite.isLocalOnly, isFalse);

    await repository.removeFavorite(favorite.id);
    expect(await queue(), hasLength(1));

    await sync.syncNow();

    expect(api.removedTargets, hasLength(1));
    expect(api.removedUserPublicIds, ['server-user']);
    expect(await queue(), isEmpty);
    favorite = await db.select(db.userFavorites).getSingle();
    expect(favorite.deletedAt, isNotNull);
    expect(favorite.userId, localUserId);
  });

  test(
    'opening a mapbox location records a history row on the server',
    () async {
      await repository.recordVisit(
        name: 'Mango Eatery',
        latitude: 10.3157,
        longitude: 123.8854,
        mapboxId: 'mapbox-2',
      );

      expect(await queue(), hasLength(1));
      expect(api.recordedTargets, isEmpty);

      await sync.syncNow();

      expect(api.recordedTargets, hasLength(1));
      expect(await queue(), isEmpty);
      final history = await db.select(db.userHistories).getSingle();
      expect(history.remoteSyncedAt, isNotNull);
      expect(history.isLocalOnly, isFalse);
      expect(api.histories.single.viewCount, 1);
    },
  );

  test('history remove is saved locally, then synced', () async {
    await repository.recordVisit(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
      mapboxId: 'mapbox-2',
    );
    await sync.syncNow();
    final history = await db.select(db.userHistories).getSingle();

    await repository.removeHistory(history.id);

    expect(await queue(), hasLength(1));
    expect(await repository.watchHistory().first, isEmpty);

    await sync.syncNow();

    expect(api.removedHistoryTargets, hasLength(1));
    expect(api.removedHistoryUserPublicIds, ['server-user']);
    expect(await queue(), isEmpty);
    final removed = await db.select(db.userHistories).getSingle();
    expect(removed.deletedAt, isNotNull);
  });

  test(
    'signed-out actions stay local and do not create outbox entries',
    () async {
      final localOnlyRepository = UserPlacesRepository(db);

      await localOnlyRepository.toggleFavorite(
        name: 'Mango Eatery',
        latitude: 10.3157,
        longitude: 123.8854,
        mapboxId: 'mapbox-3',
      );

      expect(await queue(), isEmpty);
      final favorite = await db.select(db.userFavorites).getSingle();
      expect(favorite.isLocalOnly, isFalse);
      expect(favorite.remoteSyncedAt, isNull);
    },
  );

  test('a local custom place never creates a server operation', () async {
    await repository.toggleFavorite(
      name: 'My Place',
      latitude: 10.3157,
      longitude: 123.8854,
      isCustomLocation: true,
    );

    expect(await queue(), isEmpty);
    expect(api.savedTargets, isEmpty);
    final favorite = await db.select(db.userFavorites).getSingle();
    expect(favorite.isLocalOnly, isTrue);
  });

  test('a failed upload remains queued and succeeds after a restart', () async {
    await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
      mapboxId: 'mapbox-4',
    );
    api.offline = true;

    await sync.syncNow();

    expect(await queue(), hasLength(1));
    expect(api.savedTargets, isEmpty);

    sync.dispose();
    api.offline = false;
    sync = UserPlacesSyncService(db, api, session, now: () => now);
    await sync.syncNow();

    expect(await queue(), isEmpty);
    expect(api.savedTargets, hasLength(1));
  });

  test(
    'server favorites and history restore on an empty local profile',
    () async {
      api.favorites.addAll([
        RemoteFavorite(
          userPublicId: 'server-user',
          place: mapboxPlace('mapbox-5'),
          createdAt: DateTime.utc(2026, 12, 1),
          updatedAt: DateTime.utc(2026, 12, 2),
          deletedAt: null,
        ),
        RemoteFavorite(
          userPublicId: 'some-other-user',
          place: mapboxPlace('mapbox-other'),
          createdAt: DateTime.utc(2026, 12, 1),
          updatedAt: DateTime.utc(2026, 12, 2),
          deletedAt: null,
        ),
      ]);
      api.histories.add(
        RemoteHistory(
          userPublicId: 'server-user',
          place: mapboxPlace('mapbox-5'),
          firstViewedAt: DateTime.utc(2026, 12, 1),
          lastViewedAt: DateTime.utc(2026, 12, 2),
          viewCount: 4,
          updatedAt: DateTime.utc(2026, 12, 2),
          deletedAt: null,
        ),
      );

      await sync.syncNow();

      final favorites = await db.select(db.userFavorites).get();
      expect(favorites, hasLength(1));
      expect(favorites.single.mapboxId, 'mapbox-5');
      expect(favorites.single.remoteSyncedAt, isNotNull);
      final histories = await db.select(db.userHistories).get();
      expect(histories, hasLength(1));
      expect(histories.single.viewCount, 4);
    },
  );

  test('server catalog entries import the referenced place', () async {
    const placePublicId = '11111111-1111-1111-1111-111111111111';
    api.favorites.add(
      RemoteFavorite(
        userPublicId: 'server-user',
        place: const RemotePlace(
          placePublicId: placePublicId,
          mapboxId: null,
          placeName: 'Catalog place',
          placeAddress: '1 Catalog Street',
          placeLatitude: 10.3,
          placeLongitude: 123.9,
          placePhone: '09171234567',
          placeEmail: 'place@example.com',
          categoryCode: 'RESTAURANTS',
          ownerUserId: null,
        ),
        createdAt: DateTime.utc(2026, 12, 1),
        updatedAt: DateTime.utc(2026, 12, 2),
        deletedAt: null,
      ),
    );
    api.histories.add(
      RemoteHistory(
        userPublicId: 'server-user',
        place: const RemotePlace(
          placePublicId: placePublicId,
          mapboxId: null,
          placeName: 'Catalog place',
          placeAddress: '1 Catalog Street',
          placeLatitude: 10.3,
          placeLongitude: 123.9,
          placePhone: '09171234567',
          placeEmail: 'place@example.com',
          categoryCode: 'RESTAURANTS',
          ownerUserId: null,
        ),
        firstViewedAt: DateTime.utc(2026, 12, 1),
        lastViewedAt: DateTime.utc(2026, 12, 2),
        viewCount: 2,
        updatedAt: DateTime.utc(2026, 12, 2),
        deletedAt: null,
      ),
    );

    await sync.syncNow();

    final place = await db.select(db.places).getSingle();
    expect(place.publicId, placePublicId);
    expect(place.source.name, 'server');
    expect(place.categoryCode, 'RESTAURANTS');
    final favorite = await db.select(db.userFavorites).getSingle();
    expect(favorite.placeId, place.id);
    expect(favorite.mapboxId, isNull);
    final history = await db.select(db.userHistories).getSingle();
    expect(history.placeId, place.id);
    expect(history.mapboxId, isNull);
  });

  test(
    'existing local favorites upload once before the first report',
    () async {
      await db.userFavoriteDao.toggleMapbox(
        localUserId,
        'mapbox-6',
        name: 'Old Favorite',
        latitude: 10.3157,
        longitude: 123.8854,
      );

      await sync.syncNow();

      expect(api.savedTargets, hasLength(1));
      expect(await queue(), isEmpty);
      final favorite = await db.select(db.userFavorites).getSingle();
      expect(favorite.remoteSyncedAt, isNotNull);

      final savedCount = api.savedTargets.length;
      await sync.syncNow();
      expect(api.savedTargets, hasLength(savedCount));
    },
  );

  test(
    'server removals propagate and a later server restore reappears',
    () async {
      final place = mapboxPlace('mapbox-8');
      api.favorites.add(
        RemoteFavorite(
          userPublicId: 'server-user',
          place: place,
          createdAt: DateTime.utc(2026, 12, 1),
          updatedAt: DateTime.utc(2026, 12, 2),
          deletedAt: null,
        ),
      );
      api.histories.add(
        RemoteHistory(
          userPublicId: 'server-user',
          place: place,
          firstViewedAt: DateTime.utc(2026, 12, 1),
          lastViewedAt: DateTime.utc(2026, 12, 2),
          viewCount: 1,
          updatedAt: DateTime.utc(2026, 12, 2),
          deletedAt: null,
        ),
      );

      await sync.syncNow();
      expect((await db.select(db.userFavorites).getSingle()).deletedAt, isNull);
      expect((await db.select(db.userHistories).getSingle()).deletedAt, isNull);

      final tombstone = DateTime.utc(2026, 12, 3);
      api.favorites[0] = RemoteFavorite(
        userPublicId: 'server-user',
        place: place,
        createdAt: DateTime.utc(2026, 12, 1),
        updatedAt: tombstone,
        deletedAt: tombstone,
      );
      api.histories[0] = RemoteHistory(
        userPublicId: 'server-user',
        place: place,
        firstViewedAt: DateTime.utc(2026, 12, 1),
        lastViewedAt: DateTime.utc(2026, 12, 2),
        viewCount: 1,
        updatedAt: tombstone,
        deletedAt: tombstone,
      );

      await sync.syncNow();
      expect(
        (await db.select(db.userFavorites).getSingle()).deletedAt,
        isNotNull,
      );
      expect(
        (await db.select(db.userHistories).getSingle()).deletedAt,
        isNotNull,
      );

      api.favorites[0] = RemoteFavorite(
        userPublicId: 'server-user',
        place: place,
        createdAt: DateTime.utc(2026, 12, 1),
        updatedAt: DateTime.utc(2026, 12, 4),
        deletedAt: null,
      );
      api.histories[0] = RemoteHistory(
        userPublicId: 'server-user',
        place: place,
        firstViewedAt: DateTime.utc(2026, 12, 1),
        lastViewedAt: DateTime.utc(2026, 12, 4),
        viewCount: 2,
        updatedAt: DateTime.utc(2026, 12, 4),
        deletedAt: null,
      );

      await sync.syncNow();
      expect((await db.select(db.userFavorites).getSingle()).deletedAt, isNull);
      expect((await db.select(db.userHistories).getSingle()).deletedAt, isNull);
    },
  );

  test(
    'removing a history row missing on the server still clears its queue',
    () async {
      await db.userHistoryDao.recordMapboxView(
        localUserId,
        'mapbox-7',
        name: 'Mango Eatery',
        latitude: 10.3157,
        longitude: 123.8854,
      );
      final history = await db.select(db.userHistories).getSingle();

      await repository.removeHistory(history.id);
      await sync.syncNow();

      expect(api.removedHistoryTargets, hasLength(1));
      expect(await queue(), isEmpty);
      expect(
        (await db.select(db.userHistories).getSingle()).deletedAt,
        isNotNull,
      );
    },
  );

  test('clearing account data discards queued operations', () async {
    await repository.toggleFavorite(
      name: 'Mango Eatery',
      latitude: 10.3157,
      longitude: 123.8854,
      mapboxId: 'mapbox-9',
    );
    expect(await queue(), hasLength(1));

    await ProfileRepository(db.profileDao).clearLocalAccountData();

    expect(await queue(), isEmpty);
    expect(await db.select(db.userFavorites).get(), isEmpty);
  });

  test(
    'removing a favorite missing on the server still clears its queue',
    () async {
      await db.userFavoriteDao.toggleMapbox(
        localUserId,
        'mapbox-7',
        name: 'Mango Eatery',
        latitude: 10.3157,
        longitude: 123.8854,
      );
      final favorite = await db.select(db.userFavorites).getSingle();

      await repository.removeFavorite(favorite.id);
      await sync.syncNow();

      expect(api.removedTargets, hasLength(1));
      expect(await queue(), isEmpty);
      expect(
        (await db.select(db.userFavorites).getSingle()).deletedAt,
        isNotNull,
      );
    },
  );
}
