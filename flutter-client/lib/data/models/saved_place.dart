import 'package:flutter/foundation.dart';

@immutable
class SavedPlace {
  const SavedPlace({
    required this.id,
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.phone,
    this.email,
    this.logoUrl,
    this.isCustomLocation = false,
  });

  final String id;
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
