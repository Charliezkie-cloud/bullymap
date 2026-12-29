part of 'app_database.dart';

extension _V4ToV5Migration on AppDatabase {
  Future<void> _migrateV4ToV5(Migrator m, Schema5 schema) async {
    final legacyProfiles = await _readLegacyProfiles();
    final customPlaces = await _readLegacyCustomPlaces();
    final favorites = await _readLegacyFavorites();
    final histories = await _readLegacyHistory();

    await customStatement(
      'ALTER TABLE "profiles" RENAME TO "legacy_v4_profiles"',
    );
    await customStatement(
      'ALTER TABLE "custom_locations" RENAME TO "legacy_v4_custom_locations"',
    );
    await customStatement(
      'ALTER TABLE "history" RENAME TO "legacy_v4_history"',
    );
    await customStatement(
      'ALTER TABLE "favorites" RENAME TO "legacy_v4_favorites"',
    );

    await m.createTable(schema.users);
    await m.createTable(schema.profiles);
    await m.createTable(schema.categories);
    await m.createTable(schema.places);
    await m.createTable(schema.placeSubmissions);
    await m.createTable(schema.userFavorites);
    await m.createTable(schema.userHistories);
    await m.createIndex(schema.idxUsersPublicId);
    await m.createIndex(schema.idxUsersEmail);
    await m.createIndex(schema.idxProfilesUpdatedAt);
    await m.createIndex(schema.idxCategoriesActiveSort);
    await m.createIndex(schema.idxPlacesPublicId);
    await m.createIndex(schema.idxPlacesOwner);
    await m.createIndex(schema.idxPlacesCategorySource);
    await m.createIndex(schema.idxPlacesCoordinates);
    await m.createIndex(schema.idxPlaceSubmissionsPublicId);
    await m.createIndex(schema.idxPlaceSubmissionsPlace);
    await m.createIndex(schema.idxPlaceSubmissionsSubmitter);
    await m.createIndex(schema.idxPlaceSubmissionsReviewQueue);
    await m.createIndex(schema.idxUserFavoritesUserCreated);
    await m.createIndex(schema.idxUserFavoritesPlace);
    await m.createIndex(schema.idxUserHistoriesUserLastViewed);
    await m.createIndex(schema.idxUserHistoriesPlace);
    await _seedCategories();

    final now = DateTime.now().toUtc();
    final currentUserId = legacyProfiles.isEmpty
        ? null
        : legacyProfiles.first.id;

    await _copyProfilesToUsersAndProfiles(legacyProfiles);
    final expectedCounts = await _copyPlacesAndSavedPlaces(
      customPlaces: customPlaces,
      favorites: favorites,
      histories: histories,
      currentUserId: currentUserId,
      now: now,
    );

    final userCount = (await select(users).get()).length;
    final profileCount = (await select(profiles).get()).length;
    final placeCount = (await select(places).get()).length;
    final favoriteCount =
        (await customSelect(
          'SELECT "user_id" FROM "UserFavorites"',
        ).get()).length;
    final historyCount =
        (await customSelect(
          'SELECT "user_id" FROM "UserHistories"',
        ).get()).length;

    if (userCount != legacyProfiles.length ||
        profileCount != legacyProfiles.length) {
      throw StateError('Profile data was not fully migrated to v5.');
    }
    if (favoriteCount != expectedCounts.favorites ||
        historyCount != expectedCounts.histories) {
      throw StateError('Saved-place data was not fully migrated to v5.');
    }
    if (placeCount != expectedCounts.places) {
      throw StateError('Places data was not fully migrated to v5.');
    }

    await customStatement('DROP TABLE "legacy_v4_profiles"');
    await customStatement('DROP TABLE "legacy_v4_custom_locations"');
    await customStatement('DROP TABLE "legacy_v4_history"');
    await customStatement('DROP TABLE "legacy_v4_favorites"');
  }

  Future<void> _copyProfilesToUsersAndProfiles(
    List<_LegacyProfile> legacyProfiles,
  ) async {
    await batch((batch) {
      for (final profile in legacyProfiles) {
        batch.insert(
          users,
          UsersCompanion.insert(
            id: Value(profile.id),
            email: profile.email,
            role: UserRole.member,
            createdAt: Value(profile.createdAt),
            updatedAt: Value(profile.updatedAt),
          ),
        );
        batch.insert(
          profiles,
          ProfilesCompanion.insert(
            userId: profile.id,
            firstName: profile.firstName,
            middleName: Value(profile.middleName),
            lastName: profile.lastName,
            suffix: Value(profile.suffix),
            birthDate: Value(profile.birthDate),
            phone: Value(profile.phone),
            location: Value(profile.location),
            createdAt: Value(profile.createdAt),
            updatedAt: Value(profile.updatedAt),
          ),
        );
      }
    });
  }

  Future<({int places, int favorites, int histories})>
  _copyPlacesAndSavedPlaces({
    required List<_LegacyCustomPlace> customPlaces,
    required List<_LegacySnapshot> favorites,
    required List<_LegacySnapshot> histories,
    required String? currentUserId,
    required DateTime now,
  }) async {
    final existingCategories = await select(categories).get();
    final categoryCodesByName = {
      for (final category in existingCategories)
        category.name.toLowerCase(): category.code,
    };
    final usedCategoryCodes = existingCategories
        .map((category) => category.code.toUpperCase())
        .toSet();
    final newCategories = <({String code, String name})>[];

    String categoryCodeFor(String rawLabel) {
      final label = rawLabel.trim().isEmpty ? 'Uncategorized' : rawLabel.trim();
      final name = label.length > 100 ? label.substring(0, 100) : label;
      final existing = categoryCodesByName[name.toLowerCase()];
      if (existing != null) return existing;

      final code = localCategoryCode(name, usedCategoryCodes);
      usedCategoryCodes.add(code);
      categoryCodesByName[name.toLowerCase()] = code;
      newCategories.add((code: code, name: name));
      return code;
    }

    final uuid = const Uuid();
    final customPlaceIdByCoordinates = <String, String>{};
    final placesToInsert = <PlacesCompanion>[];

    for (final place in customPlaces) {
      final id = uuid.v7();
      customPlaceIdByCoordinates.putIfAbsent(
        _coordinateKey(place.latitude, place.longitude),
        () => id,
      );
      placesToInsert.add(
        PlacesCompanion.insert(
          id: Value(id),
          ownerUserId: Value(currentUserId),
          categoryCode: Value(categoryCodeFor(place.category)),
          name: place.name,
          latitude: place.latitude,
          longitude: place.longitude,
          logoUrl: Value(place.logoUrl),
          address: Value(place.address),
          phone: Value(place.phone),
          email: Value(place.email),
          source: PlaceSource.localCustom,
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    }

    final snapshots = [...favorites, ...histories];
    final snapshotPlaceIds = <_LegacySnapshot, String>{};
    final groupedSnapshots = <String, List<_LegacySnapshot>>{};

    for (final snapshot in snapshots) {
      final coordinateKey = _coordinateKey(
        snapshot.latitude,
        snapshot.longitude,
      );
      if (snapshot.isCustomLocation) {
        final customPlaceId = customPlaceIdByCoordinates[coordinateKey];
        if (customPlaceId != null) {
          snapshotPlaceIds[snapshot] = customPlaceId;
          continue;
        }
      }
      groupedSnapshots.putIfAbsent(coordinateKey, () => []).add(snapshot);
    }

    for (final group in groupedSnapshots.values) {
      final latest = group.reduce(
        (current, candidate) => candidate.updatedAt.isAfter(current.updatedAt)
            ? candidate
            : current,
      );
      final earliestCreated = group
          .map((snapshot) => snapshot.createdAt)
          .reduce(
            (current, candidate) =>
                candidate.isBefore(current) ? candidate : current,
          );
      final source = group.any((snapshot) => snapshot.isCustomLocation)
          ? PlaceSource.localCustom
          : PlaceSource.mapbox;
      final id = uuid.v7();
      placesToInsert.add(
        PlacesCompanion.insert(
          id: Value(id),
          ownerUserId: Value(
            source == PlaceSource.localCustom ? currentUserId : null,
          ),
          name: latest.name,
          latitude: latest.latitude,
          longitude: latest.longitude,
          logoUrl: Value(latest.logoUrl),
          address: Value(latest.address),
          phone: Value(latest.phone),
          email: Value(latest.email),
          source: source,
          createdAt: Value(earliestCreated),
          updatedAt: Value(latest.updatedAt),
        ),
      );
      for (final snapshot in group) {
        snapshotPlaceIds[snapshot] = id;
      }
    }

    await batch((batch) {
      for (final category in newCategories) {
        batch.insert(
          categories,
          CategoriesCompanion.insert(
            code: category.code,
            name: category.name,
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }
      for (final place in placesToInsert) {
        batch.insert(places, place);
      }
    });

    if (currentUserId != null) {
      // The v5 tables do not have the v6 identity and snapshot columns, so
      // write their pre-v6 shape directly instead of using current companions.
      for (final favorite in favorites) {
        await customStatement(
          'INSERT INTO "UserFavorites" '
          '("user_id", "place_id", "created_at", "updated_at") '
          'VALUES (?, ?, ?, ?)',
          [
            currentUserId,
            snapshotPlaceIds[favorite]!,
            favorite.createdAt.toUtc().toIso8601String(),
            favorite.updatedAt.toUtc().toIso8601String(),
          ],
        );
      }
      for (final history in histories) {
        await customStatement(
          'INSERT INTO "UserHistories" '
          '("user_id", "place_id", "first_viewed_at", "last_viewed_at", '
          '"view_count", "updated_at") VALUES (?, ?, ?, ?, ?, ?)',
          [
            currentUserId,
            snapshotPlaceIds[history]!,
            history.createdAt.toUtc().toIso8601String(),
            history.lastVisitedAt!.toUtc().toIso8601String(),
            1,
            history.updatedAt.toUtc().toIso8601String(),
          ],
        );
      }
    }

    return (
      places: customPlaces.length + groupedSnapshots.length,
      favorites: currentUserId == null ? 0 : favorites.length,
      histories: currentUserId == null ? 0 : histories.length,
    );
  }

  Future<List<_LegacyProfile>> _readLegacyProfiles() async {
    final rows = await customSelect(
      'SELECT * FROM "profiles" ORDER BY updated_at DESC',
    ).get();
    return rows
        .map(
          (row) => _LegacyProfile(
            id: _requiredString(row.data['id'], 'profiles.id'),
            email: _requiredString(row.data['email'], 'profiles.email'),
            firstName: _requiredString(
              row.data['first_name'],
              'profiles.first_name',
            ),
            middleName: _optionalString(row.data['middle_name']),
            lastName: _requiredString(
              row.data['last_name'],
              'profiles.last_name',
            ),
            suffix: _optionalString(row.data['suffix']),
            birthDate: _optionalLocalDateTime(row.data['birth_date']),
            phone: _optionalString(row.data['phone']),
            location: _optionalString(row.data['location']),
            createdAt: _requiredUtcDateTime(
              row.data['created_at'],
              'profiles.created_at',
            ),
            updatedAt: _requiredUtcDateTime(
              row.data['updated_at'],
              'profiles.updated_at',
            ),
          ),
        )
        .toList();
  }

  Future<List<_LegacyCustomPlace>> _readLegacyCustomPlaces() async {
    final rows = await customSelect('SELECT * FROM "custom_locations"').get();
    return rows
        .map(
          (row) => _LegacyCustomPlace(
            name: _requiredString(row.data['name'], 'custom_locations.name'),
            category: _requiredString(
              row.data['category'],
              'custom_locations.category',
            ),
            latitude: _requiredDouble(
              row.data['latitude'],
              'custom_locations.latitude',
            ),
            longitude: _requiredDouble(
              row.data['longitude'],
              'custom_locations.longitude',
            ),
            logoUrl: _optionalString(row.data['logo_url']),
            address: _optionalString(row.data['address']),
            phone: _optionalString(row.data['phone']),
            email: _optionalString(row.data['email']),
          ),
        )
        .toList();
  }

  Future<List<_LegacySnapshot>> _readLegacyFavorites() async {
    final rows = await customSelect('SELECT * FROM "favorites"').get();
    return rows
        .map(
          (row) => _LegacySnapshot(
            name: _requiredString(row.data['name'], 'favorites.name'),
            address: _optionalString(row.data['address']),
            latitude: _requiredDouble(
              row.data['latitude'],
              'favorites.latitude',
            ),
            longitude: _requiredDouble(
              row.data['longitude'],
              'favorites.longitude',
            ),
            phone: _optionalString(row.data['phone']),
            email: _optionalString(row.data['email']),
            logoUrl: _optionalString(row.data['logo_url']),
            isCustomLocation: _requiredBool(
              row.data['is_custom_location'],
              'favorites.is_custom_location',
            ),
            lastVisitedAt: null,
            createdAt: _requiredUtcDateTime(
              row.data['created_at'],
              'favorites.created_at',
            ),
            updatedAt: _requiredUtcDateTime(
              row.data['updated_at'],
              'favorites.updated_at',
            ),
          ),
        )
        .toList();
  }

  Future<List<_LegacySnapshot>> _readLegacyHistory() async {
    final rows = await customSelect('SELECT * FROM "history"').get();
    return rows
        .map(
          (row) => _LegacySnapshot(
            name: _requiredString(row.data['name'], 'history.name'),
            address: _optionalString(row.data['address']),
            latitude: _requiredDouble(row.data['latitude'], 'history.latitude'),
            longitude: _requiredDouble(
              row.data['longitude'],
              'history.longitude',
            ),
            phone: _optionalString(row.data['phone']),
            email: _optionalString(row.data['email']),
            logoUrl: _optionalString(row.data['logo_url']),
            isCustomLocation: _requiredBool(
              row.data['is_custom_location'],
              'history.is_custom_location',
            ),
            lastVisitedAt: _requiredUtcDateTime(
              row.data['last_visited_at'],
              'history.last_visited_at',
            ),
            createdAt: _requiredUtcDateTime(
              row.data['created_at'],
              'history.created_at',
            ),
            updatedAt: _requiredUtcDateTime(
              row.data['updated_at'],
              'history.updated_at',
            ),
          ),
        )
        .toList();
  }

  static String _coordinateKey(double latitude, double longitude) {
    return '$latitude|$longitude';
  }

  static String _requiredString(Object? value, String field) {
    if (value is String) return value;
    throw StateError('Expected a string for $field, got $value');
  }

  static String? _optionalString(Object? value) {
    if (value == null) return null;
    if (value is String) return value;
    throw StateError('Expected a nullable string, got $value');
  }

  static double _requiredDouble(Object? value, String field) {
    if (value is num) return value.toDouble();
    throw StateError('Expected a number for $field, got $value');
  }

  static bool _requiredBool(Object? value, String field) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    throw StateError('Expected a boolean for $field, got $value');
  }

  static DateTime _requiredUtcDateTime(Object? value, String field) {
    final parsed = _dateTime(value, field);
    return parsed.toUtc();
  }

  static DateTime? _optionalLocalDateTime(Object? value) {
    if (value == null) return null;
    return _dateTime(value, 'profiles.birth_date');
  }

  static DateTime _dateTime(Object? value, String field) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.parse(value);
    throw StateError('Expected a date for $field, got $value');
  }
}

class _LegacyProfile {
  const _LegacyProfile({
    required this.id,
    required this.email,
    required this.firstName,
    required this.middleName,
    required this.lastName,
    required this.suffix,
    required this.birthDate,
    required this.phone,
    required this.location,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String email;
  final String firstName;
  final String? middleName;
  final String lastName;
  final String? suffix;
  final DateTime? birthDate;
  final String? phone;
  final String? location;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class _LegacyCustomPlace {
  const _LegacyCustomPlace({
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.logoUrl,
    required this.address,
    required this.phone,
    required this.email,
  });

  final String name;
  final String category;
  final double latitude;
  final double longitude;
  final String? logoUrl;
  final String? address;
  final String? phone;
  final String? email;
}

class _LegacySnapshot {
  const _LegacySnapshot({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.phone,
    required this.email,
    required this.logoUrl,
    required this.isCustomLocation,
    required this.lastVisitedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final String? phone;
  final String? email;
  final String? logoUrl;
  final bool isCustomLocation;
  final DateTime? lastVisitedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
}
