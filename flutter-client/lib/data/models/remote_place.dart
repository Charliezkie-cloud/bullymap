class RemotePlace {
  const RemotePlace({
    required this.placePublicId,
    required this.mapboxId,
    required this.placeName,
    required this.placeAddress,
    required this.placeLatitude,
    required this.placeLongitude,
    required this.placePhone,
    required this.placeEmail,
    required this.categoryCode,
    required this.ownerUserId,
  });

  final String? placePublicId;
  final String? mapboxId;
  final String placeName;
  final String? placeAddress;
  final double placeLatitude;
  final double placeLongitude;
  final String? placePhone;
  final String? placeEmail;
  final String? categoryCode;
  final String? ownerUserId;
}
