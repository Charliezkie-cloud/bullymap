import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/models/categories.dart';
import 'package:bullymap/data/models/category_seeds.dart';
import 'package:bullymap/data/models/enums/place_source.dart';
import 'package:bullymap/data/models/places.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

part 'place_dao.g.dart';

@DriftAccessor(tables: [Places, Categories])
class PlaceDao extends DatabaseAccessor<AppDatabase> with _$PlaceDaoMixin {
  PlaceDao(super.db);

  Future<List<PlaceRow>> getLocalByCategory(String category) async {
    final categoryRow = await findCategory(category);
    if (categoryRow == null) return [];

    final query = select(places)
      ..where(
        (place) =>
            place.source.equalsValue(PlaceSource.localCustom) &
            place.categoryCode.equals(categoryRow.code) &
            place.deletedAt.isNull(),
      );
    return query.get();
  }

  Future<CategoryRow?> findCategory(String category) async {
    final normalized = category.trim().toLowerCase();
    if (normalized.isEmpty) return null;

    final rows = await select(categories).get();
    for (final row in rows) {
      if (row.name.toLowerCase() == normalized ||
          row.code.toLowerCase() == normalized) {
        return row;
      }
    }
    return null;
  }

  Future<void> insertLocalPlace({
    required String name,
    required String category,
    required double latitude,
    required double longitude,
    required String email,
    String? ownerUserId,
    String? logoUrl,
    String? address,
    String? phone,
  }) async {
    final now = DateTime.now().toUtc();
    final categoryCode = await _ensureCategoryCode(category);

    await into(places).insert(
      PlacesCompanion.insert(
        id: Value(const Uuid().v7()),
        ownerUserId: Value(ownerUserId),
        categoryCode: Value(categoryCode),
        name: name,
        latitude: latitude,
        longitude: longitude,
        email: Value(email),
        logoUrl: Value(logoUrl),
        address: Value(address),
        phone: Value(phone),
        source: PlaceSource.localCustom,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<PlaceRow?> findById(String id) async {
    return (select(places)..where((place) => place.id.equals(id)))
        .getSingleOrNull();
  }

  Future<PlaceRow?> findByPublicId(String publicId) async {
    return (select(places)..where((place) => place.publicId.equals(publicId)))
        .getSingleOrNull();
  }

  Future<PlaceRow> upsertServerPlace({
    required String placePublicId,
    required String name,
    required double latitude,
    required double longitude,
    String? address,
    String? phone,
    String? email,
    String? categoryCode,
  }) async {
    final now = DateTime.now().toUtc();
    String? knownCategory;
    final code = categoryCode?.trim();
    if (code != null && code.isNotEmpty) {
      final category =
          await (select(categories)..where((row) => row.code.equals(code)))
              .getSingleOrNull();
      if (category != null) knownCategory = code;
    }

    final existing =
        await (select(places)
              ..where((place) => place.publicId.equals(placePublicId)))
            .getSingleOrNull();

    if (existing != null) {
      await (update(places)..where((place) => place.id.equals(existing.id)))
          .write(
            PlacesCompanion(
              name: Value(name),
              latitude: Value(latitude),
              longitude: Value(longitude),
              address: Value(address),
              phone: Value(phone),
              email: Value(email),
              categoryCode: knownCategory == null
                  ? const Value.absent()
                  : Value(knownCategory),
              deletedAt: const Value<DateTime?>(null),
              updatedAt: Value(now),
            ),
          );
      return (select(
        places,
      )..where((place) => place.id.equals(existing.id))).getSingle();
    }

    final id = const Uuid().v7();
    await into(places).insert(
      PlacesCompanion.insert(
        id: Value(id),
        publicId: Value(placePublicId),
        name: name,
        latitude: latitude,
        longitude: longitude,
        address: Value(address),
        phone: Value(phone),
        email: Value(email),
        categoryCode: Value(knownCategory),
        source: PlaceSource.server,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    return (select(places)..where((place) => place.id.equals(id))).getSingle();
  }

  Future<PlaceRow> findOrCreateSnapshot({
    required String name,
    required double latitude,
    required double longitude,
    required PlaceSource source,
    String? ownerUserId,
    String? address,
    String? phone,
    String? email,
    String? logoUrl,
  }) async {
    final now = DateTime.now().toUtc();
    final query = select(places)
      ..where(
        (place) =>
            place.source.equalsValue(source) &
            place.latitude.equals(latitude) &
            place.longitude.equals(longitude) &
            place.deletedAt.isNull(),
      )
      ..limit(1);

    final existing = await query.getSingleOrNull();
    if (existing != null) {
      await (update(
        places,
      )..where((place) => place.id.equals(existing.id))).write(
        PlacesCompanion(
          name: Value(name),
          address: Value(address),
          phone: Value(phone),
          email: Value(email),
          logoUrl: Value(logoUrl),
          ownerUserId:
              source == PlaceSource.localCustom &&
                  ownerUserId != null &&
                  existing.ownerUserId == null
              ? Value(ownerUserId)
              : const Value.absent(),
          updatedAt: Value(now),
        ),
      );

      return (select(
        places,
      )..where((place) => place.id.equals(existing.id))).getSingle();
    }

    final id = const Uuid().v7();
    await into(places).insert(
      PlacesCompanion.insert(
        id: Value(id),
        ownerUserId: Value(ownerUserId),
        name: name,
        latitude: latitude,
        longitude: longitude,
        address: Value(address),
        phone: Value(phone),
        email: Value(email),
        logoUrl: Value(logoUrl),
        source: source,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );

    return (select(places)..where((place) => place.id.equals(id))).getSingle();
  }

  Future<String> _ensureCategoryCode(String category) async {
    final existing = await findCategory(category);
    if (existing != null) return existing.code;

    final rows = await select(categories).get();
    final usedCodes = rows.map((row) => row.code.toUpperCase()).toSet();
    final label = category.trim().isEmpty ? 'Uncategorized' : category.trim();
    final name = label.length > 100 ? label.substring(0, 100) : label;
    final code = localCategoryCode(name, usedCodes);
    final now = DateTime.now().toUtc();

    await into(categories).insert(
      CategoriesCompanion.insert(
        code: code,
        name: name,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );

    return code;
  }
}
