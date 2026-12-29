import 'package:flutter/foundation.dart';

@immutable
class UserPlace {
  const UserPlace({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.placeId,
    this.mapboxId,
    this.address,
    this.phone,
    this.email,
    this.logoUrl,
    this.isCustomLocation = false,
  });

  final String id;
  final String? placeId;
  final String? mapboxId;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final String? phone;
  final String? email;
  final String? logoUrl;
  final bool isCustomLocation;
}
