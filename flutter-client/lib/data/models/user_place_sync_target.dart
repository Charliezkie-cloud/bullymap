import '../datasources/local/app_database.dart';

class UserPlaceSyncTarget {
  const UserPlaceSyncTarget._({
    required this.placePublicId,
    required this.mapboxId,
    required this.placeName,
    required this.placeAddress,
    required this.latitude,
    required this.longitude,
  });

  final String? placePublicId;
  final String? mapboxId;
  final String? placeName;
  final String? placeAddress;
  final double? latitude;
  final double? longitude;

  bool get isPlace => placePublicId != null;
  bool get isMapbox => mapboxId != null;

  String get key => isPlace ? 'place:$placePublicId' : 'mapbox:$mapboxId';

  static UserPlaceSyncTarget? fromFavorite(
    UserFavoriteRow favorite,
    PlaceRow? place,
  ) {
    if (favorite.placeId != null) {
      return _forPlace(place?.publicId);
    }
    return _forMapbox(
      favorite.mapboxId,
      favorite.name,
      favorite.address,
      favorite.latitude,
      favorite.longitude,
    );
  }

  static UserPlaceSyncTarget? fromHistory(
    UserHistoryRow history,
    PlaceRow? place,
  ) {
    if (history.placeId != null) {
      return _forPlace(place?.publicId);
    }
    return _forMapbox(
      history.mapboxId,
      history.name,
      history.address,
      history.latitude,
      history.longitude,
    );
  }

  static UserPlaceSyncTarget? fromSyncEntry(UserPlaceSyncEntryRow entry) {
    if (entry.placePublicId != null) {
      return _forPlace(entry.placePublicId);
    }
    return _forMapbox(
      entry.mapboxId,
      entry.placeName,
      entry.placeAddress,
      entry.latitude,
      entry.longitude,
    );
  }

  static UserPlaceSyncTarget? fromRemotePlace({
    required String? placePublicId,
    required String? mapboxId,
    required String placeName,
    required String? placeAddress,
    required double latitude,
    required double longitude,
  }) {
    if (placePublicId != null) {
      return _forPlace(placePublicId);
    }
    return _forMapbox(mapboxId, placeName, placeAddress, latitude, longitude);
  }

  static UserPlaceSyncTarget? _forPlace(String? rawPlacePublicId) {
    final placePublicId = rawPlacePublicId?.trim();
    if (placePublicId == null || placePublicId.isEmpty) return null;
    return UserPlaceSyncTarget._(
      placePublicId: placePublicId,
      mapboxId: null,
      placeName: null,
      placeAddress: null,
      latitude: null,
      longitude: null,
    );
  }

  static UserPlaceSyncTarget? _forMapbox(
    String? rawMapboxId,
    String? rawName,
    String? rawAddress,
    double? rawLatitude,
    double? rawLongitude,
  ) {
    final mapboxId = rawMapboxId?.trim();
    final name = rawName?.trim();
    final address = rawAddress?.trim();
    final latitude = _coordinate(rawLatitude, -90, 90);
    final longitude = _coordinate(rawLongitude, -180, 180);
    if (mapboxId == null ||
        mapboxId.isEmpty ||
        mapboxId.length > 255 ||
        name == null ||
        name.isEmpty ||
        name.length > 100 ||
        (address != null && address.length > 255) ||
        latitude == null ||
        longitude == null) {
      return null;
    }
    return UserPlaceSyncTarget._(
      placePublicId: null,
      mapboxId: mapboxId,
      placeName: name,
      placeAddress: address != null && address.isNotEmpty ? address : null,
      latitude: latitude,
      longitude: longitude,
    );
  }

  static double? _coordinate(double? value, double minimum, double maximum) {
    if (value == null || !value.isFinite) return null;
    if (value < minimum || value > maximum) return null;
    return double.parse(value.toStringAsFixed(6));
  }
}
