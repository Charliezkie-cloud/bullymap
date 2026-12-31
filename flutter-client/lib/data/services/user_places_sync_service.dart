import 'dart:async';

import 'package:bullymap/core/auth/auth_session.dart';
import 'package:bullymap/core/network/api_client.dart';
import 'package:bullymap/core/network/api_failure.dart';
import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/enums/user_place_sync_operation.dart';
import 'package:bullymap/data/models/remote_favorite.dart';
import 'package:bullymap/data/models/remote_history.dart';
import 'package:bullymap/data/models/remote_place.dart';
import 'package:bullymap/data/models/user_place_sync_target.dart';
import 'package:bullymap/data/services/user_places_api.dart';
import 'package:flutter/widgets.dart';

enum _SyncOutcome { completed, retry, stopped }

typedef _SyncActor = ({String localUserId, String serverUserId});

class UserPlacesSyncService {
  UserPlacesSyncService(
    this._db,
    this._api,
    this._auth, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final UserPlacesApi _api;
  final AuthSession _auth;
  final DateTime Function() _now;

  static final UserPlacesSyncService instance = UserPlacesSyncService(
    AppDatabase.instance,
    UserPlacesApi(ApiClient.instance.dio),
    AuthSession.instance,
  );

  static const _initialRetryDelay = Duration(seconds: 5);
  static const _maximumRetryDelay = Duration(minutes: 5);

  Timer? _retryTimer;
  Future<void>? _active;
  bool _rerun = false;
  bool _started = false;
  int _retryAttempt = 0;
  AppLifecycleListener? _lifecycle;

  void start() {
    if (_started) return;
    _started = true;
    _auth.state.addListener(_onAuthStateChanged);
    _lifecycle = AppLifecycleListener(onResume: () => kick(force: true));
    kick(force: true);
  }

  void dispose() {
    _auth.state.removeListener(_onAuthStateChanged);
    _retryTimer?.cancel();
    _lifecycle?.dispose();
    _lifecycle = null;
    _started = false;
  }

  void _onAuthStateChanged() {
    if (_auth.isSignedIn) {
      kick(force: true);
    } else {
      _retryTimer?.cancel();
      _retryTimer = null;
      _retryAttempt = 0;
    }
  }

  void kick({bool force = false}) {
    if (!_auth.isSignedIn) {
      _retryTimer?.cancel();
      _retryTimer = null;
      return;
    }
    if (_active != null) {
      _rerun = true;
      return;
    }
    if (!force && _retryTimer != null) return;
    _retryTimer?.cancel();
    _retryTimer = null;
    _startRun();
  }

  Future<void> syncNow() async {
    if (!_auth.isSignedIn) return;
    _retryTimer?.cancel();
    _retryTimer = null;
    final active = _active;
    if (active != null) {
      _rerun = false;
      await active;
    }
    _rerun = false;
    await _startRun();
  }

  Future<void> _startRun() {
    _retryTimer?.cancel();
    _retryTimer = null;
    final run = _runSafely();
    _active = run;
    unawaited(
      run.whenComplete(() {
        if (!identical(_active, run)) return;
        _active = null;
        if (_rerun && _auth.isSignedIn) {
          _rerun = false;
          _startRun();
        }
      }),
    );
    return run;
  }

  Future<void> _runSafely() async {
    try {
      final outcome = await _sync();
      switch (outcome) {
        case _SyncOutcome.completed:
          _retryAttempt = 0;
        case _SyncOutcome.retry:
          _scheduleRetry();
        case _SyncOutcome.stopped:
          break;
      }
    } catch (_) {
      debugPrint('User places sync failed.');
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    if (!_auth.isSignedIn) return;
    _retryTimer?.cancel();
    var delay = _initialRetryDelay;
    for (var index = 0; index < _retryAttempt; index++) {
      delay *= 2;
      if (delay >= _maximumRetryDelay) {
        delay = _maximumRetryDelay;
        break;
      }
    }
    _retryAttempt++;
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      kick(force: true);
    });
  }

  Future<_SyncOutcome> _sync() async {
    final actor = await _actor();
    if (actor == null) return _SyncOutcome.stopped;

    await _backfill(actor);
    if (!await _actorIsCurrent(actor)) return _SyncOutcome.stopped;

    final drained = await _drain(actor);
    if (drained != _SyncOutcome.completed) return drained;
    return _pull(actor);
  }

  Future<_SyncActor?> _actor() async {
    final session = _auth.currentSession;
    if (!_auth.isSignedIn || session == null) return null;
    final localUser = await _db.profileDao.getCurrentUser();
    if (localUser == null) return null;
    return (localUserId: localUser.id, serverUserId: session.userId);
  }

  Future<bool> _actorIsCurrent(_SyncActor actor) async {
    final session = _auth.currentSession;
    if (!_auth.isSignedIn ||
        session == null ||
        session.userId != actor.serverUserId) {
      return false;
    }
    final localUser = await _db.profileDao.getCurrentUser();
    return localUser?.id == actor.localUserId;
  }

  Future<void> _backfill(_SyncActor actor) async {
    if (!await _actorIsCurrent(actor)) return;

    final favorites = await _db.userFavoriteDao
        .watchForUser(actor.localUserId, limit: null)
        .first;
    for (final entry in favorites) {
      final favorite = entry.favorite;
      final target = UserPlaceSyncTarget.fromFavorite(favorite, entry.place);
      if (target == null) {
        if (!favorite.isLocalOnly) {
          await _db.userPlaceSyncDao.markFavoriteLocalOnly(favorite.id);
        }
        continue;
      }
      if (favorite.isLocalOnly || favorite.remoteSyncedAt != null) continue;
      if (await _db.userPlaceSyncDao.hasPendingFavorite(
        localUserId: actor.localUserId,
        serverUserId: actor.serverUserId,
        target: target,
      )) {
        continue;
      }
      await _db.userPlaceSyncDao.enqueue(
        localUserId: actor.localUserId,
        serverUserId: actor.serverUserId,
        operation: UserPlaceSyncOperation.favoriteSave,
        target: target,
        sortAt: favorite.createdAt,
        priority: 0,
      );
    }

    final histories = await _db.userHistoryDao
        .watchForUser(actor.localUserId, limit: null)
        .first;
    for (final entry in histories) {
      final history = entry.history;
      final target = UserPlaceSyncTarget.fromHistory(history, entry.place);
      if (target == null) {
        if (!history.isLocalOnly) {
          await _db.userPlaceSyncDao.markHistoryLocalOnly(history.id);
        }
        continue;
      }
      if (history.isLocalOnly || history.remoteSyncedAt != null) continue;
      if (await _db.userPlaceSyncDao.hasPendingHistory(
        localUserId: actor.localUserId,
        serverUserId: actor.serverUserId,
        target: target,
      )) {
        continue;
      }
      await _db.userPlaceSyncDao.enqueue(
        localUserId: actor.localUserId,
        serverUserId: actor.serverUserId,
        operation: UserPlaceSyncOperation.historyRecord,
        target: target,
        sortAt: history.lastViewedAt,
        priority: 0,
      );
    }
  }

  Future<_SyncOutcome> _drain(_SyncActor actor) async {
    while (true) {
      if (!await _actorIsCurrent(actor)) return _SyncOutcome.stopped;
      final entries = await _db.userPlaceSyncDao.pendingEntries(
        localUserId: actor.localUserId,
        serverUserId: actor.serverUserId,
      );
      if (entries.isEmpty) return _SyncOutcome.completed;

      final entry = entries.first;
      final target = UserPlaceSyncTarget.fromSyncEntry(entry);
      if (target == null) {
        await _db.userPlaceSyncDao.deleteEntry(entry.id);
        continue;
      }

      try {
        switch (entry.operation) {
          case UserPlaceSyncOperation.favoriteSave:
            final remote = await _api.saveFavorite(target);
            if (remote.userPublicId != actor.serverUserId) {
              return _SyncOutcome.retry;
            }
            if (!await _commitFavoriteSave(actor, entry, target, remote)) {
              return _SyncOutcome.stopped;
            }
          case UserPlaceSyncOperation.favoriteRemove:
            await _api.removeFavorite(
              userPublicId: actor.serverUserId,
              target: target,
            );
            if (!await _commitFavoriteRemove(actor, entry, target)) {
              return _SyncOutcome.stopped;
            }
          case UserPlaceSyncOperation.historyRecord:
            final remote = await _api.recordHistory(target);
            if (remote.userPublicId != actor.serverUserId) {
              return _SyncOutcome.retry;
            }
            if (!await _commitHistory(actor, entry, target, remote)) {
              return _SyncOutcome.stopped;
            }
          case UserPlaceSyncOperation.historyRemove:
            await _api.removeHistory(
              userPublicId: actor.serverUserId,
              target: target,
            );
            if (!await _commitHistoryRemove(actor, entry, target)) {
              return _SyncOutcome.stopped;
            }
        }
      } on ApiFailure catch (failure) {
        if (failure.kind == ApiFailureKind.notFound &&
            entry.operation == UserPlaceSyncOperation.favoriteRemove) {
          if (!await _commitFavoriteRemove(actor, entry, target)) {
            return _SyncOutcome.stopped;
          }
          continue;
        }
        if (failure.kind == ApiFailureKind.notFound &&
            entry.operation == UserPlaceSyncOperation.historyRemove) {
          if (!await _commitHistoryRemove(actor, entry, target)) {
            return _SyncOutcome.stopped;
          }
          continue;
        }
        if (failure.kind == ApiFailureKind.unauthorized) {
          return _SyncOutcome.stopped;
        }
        if (_isTransient(failure)) return _SyncOutcome.retry;
        if (!await _commitPermanentFailure(actor, entry, target)) {
          return _SyncOutcome.stopped;
        }
      }
    }
  }

  bool _isTransient(ApiFailure failure) {
    return switch (failure.kind) {
      ApiFailureKind.offline ||
      ApiFailureKind.timeout ||
      ApiFailureKind.rateLimited ||
      ApiFailureKind.server ||
      ApiFailureKind.badResponse ||
      ApiFailureKind.conflict => true,
      _ => false,
    };
  }

  Future<bool> _commitFavoriteSave(
    _SyncActor actor,
    UserPlaceSyncEntryRow entry,
    UserPlaceSyncTarget target,
    RemoteFavorite remote,
  ) {
    return _db.transaction(() async {
      if (!await _actorIsCurrent(actor)) return false;
      if (!await _db.userPlaceSyncDao.deleteEntry(entry.id)) return false;
      if (await _db.userPlaceSyncDao.hasPendingFavorite(
        localUserId: actor.localUserId,
        serverUserId: actor.serverUserId,
        target: target,
      )) {
        return true;
      }
      await _saveFavorite(actor, remote, target);
      return true;
    });
  }

  Future<bool> _commitFavoriteRemove(
    _SyncActor actor,
    UserPlaceSyncEntryRow entry,
    UserPlaceSyncTarget target,
  ) {
    return _db.transaction(() async {
      if (!await _actorIsCurrent(actor)) return false;
      if (!await _db.userPlaceSyncDao.deleteEntry(entry.id)) return false;
      if (await _db.userPlaceSyncDao.hasPendingFavorite(
        localUserId: actor.localUserId,
        serverUserId: actor.serverUserId,
        target: target,
      )) {
        return true;
      }
      await _markFavoriteDeleted(actor, target, deletedAt: _now().toUtc());
      return true;
    });
  }

  Future<bool> _commitHistory(
    _SyncActor actor,
    UserPlaceSyncEntryRow entry,
    UserPlaceSyncTarget target,
    RemoteHistory remote,
  ) {
    return _db.transaction(() async {
      if (!await _actorIsCurrent(actor)) return false;
      if (!await _db.userPlaceSyncDao.deleteEntry(entry.id)) return false;
      if (await _db.userPlaceSyncDao.hasPendingHistory(
        localUserId: actor.localUserId,
        serverUserId: actor.serverUserId,
        target: target,
      )) {
        return true;
      }
      await _saveHistory(actor, remote, target);
      return true;
    });
  }

  Future<bool> _commitHistoryRemove(
    _SyncActor actor,
    UserPlaceSyncEntryRow entry,
    UserPlaceSyncTarget target,
  ) {
    return _db.transaction(() async {
      if (!await _actorIsCurrent(actor)) return false;
      if (!await _db.userPlaceSyncDao.deleteEntry(entry.id)) return false;
      if (await _db.userPlaceSyncDao.hasPendingHistory(
        localUserId: actor.localUserId,
        serverUserId: actor.serverUserId,
        target: target,
      )) {
        return true;
      }
      await _markHistoryDeleted(actor, target, deletedAt: _now().toUtc());
      return true;
    });
  }

  Future<bool> _commitPermanentFailure(
    _SyncActor actor,
    UserPlaceSyncEntryRow entry,
    UserPlaceSyncTarget target,
  ) {
    return _db.transaction(() async {
      if (!await _actorIsCurrent(actor)) return false;
      if (!await _db.userPlaceSyncDao.deleteEntry(entry.id)) return false;
      switch (entry.operation) {
        case UserPlaceSyncOperation.favoriteSave:
        case UserPlaceSyncOperation.favoriteRemove:
          if (await _db.userPlaceSyncDao.hasPendingFavorite(
            localUserId: actor.localUserId,
            serverUserId: actor.serverUserId,
            target: target,
          )) {
            return true;
          }
          await _markFavoriteLocalOnly(actor, target);
        case UserPlaceSyncOperation.historyRecord:
        case UserPlaceSyncOperation.historyRemove:
          if (await _db.userPlaceSyncDao.hasPendingHistory(
            localUserId: actor.localUserId,
            serverUserId: actor.serverUserId,
            target: target,
          )) {
            return true;
          }
          await _markHistoryLocalOnly(actor, target);
      }
      return true;
    });
  }

  Future<_SyncOutcome> _pull(_SyncActor actor) async {
    if (!await _actorIsCurrent(actor)) return _SyncOutcome.stopped;
    final List<RemoteFavorite> favorites;
    final List<RemoteHistory> histories;
    try {
      favorites = await _api.fetchFavorites();
      histories = await _api.fetchHistory();
    } on ApiFailure catch (failure) {
      if (failure.kind == ApiFailureKind.unauthorized) {
        return _SyncOutcome.stopped;
      }
      return _SyncOutcome.retry;
    }
    if (!await _actorIsCurrent(actor)) return _SyncOutcome.stopped;

    final ownFavorites = favorites
        .where((row) => row.userPublicId == actor.serverUserId)
        .toList();
    final ownHistories = histories
        .where((row) => row.userPublicId == actor.serverUserId)
        .toList();
    final localFavorites = await _db.userFavoriteDao
        .watchForUser(actor.localUserId, limit: null)
        .first;
    final localHistories = await _db.userHistoryDao
        .watchForUser(actor.localUserId, limit: null)
        .first;

    if (!await _actorIsCurrent(actor)) return _SyncOutcome.stopped;

    await _db.transaction(() async {
      if (!await _actorIsCurrent(actor)) return;

      final favoriteKeys = {
        for (final row in ownFavorites)
          if (_targetForRemote(row.place) case final target?) target.key,
      };
      final historyKeys = {
        for (final row in ownHistories)
          if (_targetForRemote(row.place) case final target?) target.key,
      };

      for (final row in ownFavorites) {
        final target = _targetForRemote(row.place);
        if (target == null) continue;
        if (await _db.userPlaceSyncDao.hasPendingFavorite(
          localUserId: actor.localUserId,
          serverUserId: actor.serverUserId,
          target: target,
        )) {
          continue;
        }
        final existing = await _findFavorite(actor, target);
        if (row.deletedAt != null) {
          if (existing == null ||
              existing.isLocalOnly ||
              existing.remoteSyncedAt == null) {
            continue;
          }
          await _markFavoriteDeleted(actor, target, deletedAt: row.deletedAt!);
          continue;
        }
        if (existing != null && existing.isLocalOnly) continue;
        if (existing != null &&
            existing.deletedAt == null &&
            existing.remoteSyncedAt == null) {
          continue;
        }
        await _saveFavorite(actor, row, target);
      }

      for (final row in ownHistories) {
        final target = _targetForRemote(row.place);
        if (target == null) continue;
        if (await _db.userPlaceSyncDao.hasPendingHistory(
          localUserId: actor.localUserId,
          serverUserId: actor.serverUserId,
          target: target,
        )) {
          continue;
        }
        final existing = await _findHistory(actor, target);
        if (row.deletedAt != null) {
          if (existing == null ||
              existing.isLocalOnly ||
              existing.remoteSyncedAt == null) {
            continue;
          }
          await _markHistoryDeleted(actor, target, deletedAt: row.deletedAt!);
          continue;
        }
        if (existing != null && existing.isLocalOnly) continue;
        if (existing != null &&
            existing.deletedAt == null &&
            existing.remoteSyncedAt == null) {
          continue;
        }
        await _saveHistory(actor, row, target);
      }

      for (final entry in localFavorites) {
        final favorite = entry.favorite;
        if (favorite.isLocalOnly || favorite.remoteSyncedAt == null) continue;
        final target = UserPlaceSyncTarget.fromFavorite(favorite, entry.place);
        if (target == null || favoriteKeys.contains(target.key)) continue;
        if (await _db.userPlaceSyncDao.hasPendingFavorite(
          localUserId: actor.localUserId,
          serverUserId: actor.serverUserId,
          target: target,
        )) {
          continue;
        }
        await _db.userPlaceSyncDao.markRemoteFavoriteDeleted(
          userId: actor.localUserId,
          placeId: entry.favorite.placeId,
          mapboxId: entry.favorite.mapboxId,
          deletedAt: _now().toUtc(),
        );
      }

      for (final entry in localHistories) {
        final history = entry.history;
        if (history.isLocalOnly || history.remoteSyncedAt == null) continue;
        final target = UserPlaceSyncTarget.fromHistory(history, entry.place);
        if (target == null || historyKeys.contains(target.key)) continue;
        if (await _db.userPlaceSyncDao.hasPendingHistory(
          localUserId: actor.localUserId,
          serverUserId: actor.serverUserId,
          target: target,
        )) {
          continue;
        }
        await _db.userPlaceSyncDao.markRemoteHistoryDeleted(
          userId: actor.localUserId,
          placeId: entry.history.placeId,
          mapboxId: entry.history.mapboxId,
          deletedAt: _now().toUtc(),
        );
      }
    });

    return _SyncOutcome.completed;
  }

  UserPlaceSyncTarget? _targetForRemote(RemotePlace place) {
    return UserPlaceSyncTarget.fromRemotePlace(
      placePublicId: place.placePublicId,
      mapboxId: place.mapboxId,
      placeName: place.placeName,
      placeAddress: place.placeAddress,
      latitude: place.placeLatitude,
      longitude: place.placeLongitude,
    );
  }

  Future<String?> _localPlaceId(UserPlaceSyncTarget target) async {
    final publicId = target.placePublicId;
    if (publicId == null) return null;
    final place = await _db.placeDao.findByPublicId(publicId);
    return place?.id;
  }

  Future<PlaceRow?> _upsertRemotePlace(RemotePlace place) {
    final publicId = place.placePublicId;
    if (publicId == null) return Future<PlaceRow?>.value();
    return _db.placeDao.upsertServerPlace(
      placePublicId: publicId,
      name: place.placeName,
      latitude: place.placeLatitude,
      longitude: place.placeLongitude,
      address: place.placeAddress,
      phone: place.placePhone,
      email: place.placeEmail,
      categoryCode: place.categoryCode,
    );
  }

  Future<void> _saveFavorite(
    _SyncActor actor,
    RemoteFavorite remote,
    UserPlaceSyncTarget target,
  ) async {
    final placeId = await _upsertRemotePlace(remote.place);
    await _db.userPlaceSyncDao.saveRemoteFavorite(
      userId: actor.localUserId,
      placeId: placeId?.id,
      mapboxId: target.mapboxId,
      name: remote.place.placeName,
      address: remote.place.placeAddress,
      latitude: remote.place.placeLatitude,
      longitude: remote.place.placeLongitude,
      createdAt: remote.createdAt,
      updatedAt: remote.updatedAt,
      syncedAt: _now().toUtc(),
    );
  }

  Future<void> _saveHistory(
    _SyncActor actor,
    RemoteHistory remote,
    UserPlaceSyncTarget target,
  ) async {
    final placeId = await _upsertRemotePlace(remote.place);
    await _db.userPlaceSyncDao.saveRemoteHistory(
      userId: actor.localUserId,
      placeId: placeId?.id,
      mapboxId: target.mapboxId,
      name: remote.place.placeName,
      address: remote.place.placeAddress,
      latitude: remote.place.placeLatitude,
      longitude: remote.place.placeLongitude,
      firstViewedAt: remote.firstViewedAt,
      lastViewedAt: remote.lastViewedAt,
      viewCount: remote.viewCount,
      updatedAt: remote.updatedAt,
      syncedAt: _now().toUtc(),
    );
  }

  Future<void> _markFavoriteDeleted(
    _SyncActor actor,
    UserPlaceSyncTarget target, {
    required DateTime deletedAt,
  }) async {
    final placeId = await _localPlaceId(target);
    if (target.isPlace && placeId == null) return;
    await _db.userPlaceSyncDao.markRemoteFavoriteDeleted(
      userId: actor.localUserId,
      placeId: placeId,
      mapboxId: target.mapboxId,
      deletedAt: deletedAt,
    );
  }

  Future<void> _markHistoryDeleted(
    _SyncActor actor,
    UserPlaceSyncTarget target, {
    required DateTime deletedAt,
  }) async {
    final placeId = await _localPlaceId(target);
    if (target.isPlace && placeId == null) return;
    await _db.userPlaceSyncDao.markRemoteHistoryDeleted(
      userId: actor.localUserId,
      placeId: placeId,
      mapboxId: target.mapboxId,
      deletedAt: deletedAt,
    );
  }

  Future<UserFavoriteRow?> _findFavorite(
    _SyncActor actor,
    UserPlaceSyncTarget target,
  ) async {
    final placeId = await _localPlaceId(target);
    if (target.isPlace && placeId == null) return null;
    return _db.userPlaceSyncDao.findFavorite(
      userId: actor.localUserId,
      placeId: placeId,
      mapboxId: target.mapboxId,
    );
  }

  Future<UserHistoryRow?> _findHistory(
    _SyncActor actor,
    UserPlaceSyncTarget target,
  ) async {
    final placeId = await _localPlaceId(target);
    if (target.isPlace && placeId == null) return null;
    return _db.userPlaceSyncDao.findHistory(
      userId: actor.localUserId,
      placeId: placeId,
      mapboxId: target.mapboxId,
    );
  }

  Future<void> _markFavoriteLocalOnly(
    _SyncActor actor,
    UserPlaceSyncTarget target,
  ) async {
    final existing = await _findFavorite(actor, target);
    if (existing == null) return;
    await _db.userPlaceSyncDao.markFavoriteLocalOnly(existing.id);
  }

  Future<void> _markHistoryLocalOnly(
    _SyncActor actor,
    UserPlaceSyncTarget target,
  ) async {
    final existing = await _findHistory(actor, target);
    if (existing == null) return;
    await _db.userPlaceSyncDao.markHistoryLocalOnly(existing.id);
  }
}
