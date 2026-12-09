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
  });

  final String id;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
}
