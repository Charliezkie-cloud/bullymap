import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One mode drives which overlays are visible. The map itself never changes.
enum MapMode { explore, placeDetail, directionsPreview, navigating }

enum TravelMode { drive, transit, walk, bike }

class Place {
  const Place({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.category,
    this.address,
    this.rating,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
  final String? category;
  final String? address;
  final double? rating;
}

// Notifier-based providers work on Riverpod 2.x and 3.x.

class MapModeNotifier extends Notifier<MapMode> {
  @override
  MapMode build() => MapMode.explore;
  void set(MapMode mode) => state = mode;
}

final mapModeProvider =
    NotifierProvider<MapModeNotifier, MapMode>(MapModeNotifier.new);

class SelectedPlaceNotifier extends Notifier<Place?> {
  @override
  Place? build() => null;
  void select(Place? place) => state = place;
}

final selectedPlaceProvider =
    NotifierProvider<SelectedPlaceNotifier, Place?>(SelectedPlaceNotifier.new);

class TravelModeNotifier extends Notifier<TravelMode> {
  @override
  TravelMode build() => TravelMode.drive;
  void set(TravelMode mode) => state = mode;
}

final travelModeProvider =
    NotifierProvider<TravelModeNotifier, TravelMode>(TravelModeNotifier.new);

class SelectedCategoryNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void toggle(String id) => state = state == id ? null : id;
}

final selectedCategoryProvider =
    NotifierProvider<SelectedCategoryNotifier, String?>(
        SelectedCategoryNotifier.new);

enum LocationButtonState { idle, located, following }

class LocationButtonNotifier extends Notifier<LocationButtonState> {
  @override
  LocationButtonState build() => LocationButtonState.idle;
  void set(LocationButtonState s) => state = s;

  /// idle -> located -> following -> located ...
  LocationButtonState cycle() {
    state = switch (state) {
      LocationButtonState.idle => LocationButtonState.located,
      LocationButtonState.located => LocationButtonState.following,
      LocationButtonState.following => LocationButtonState.located,
    };
    return state;
  }
}

final locationButtonProvider =
    NotifierProvider<LocationButtonNotifier, LocationButtonState>(
        LocationButtonNotifier.new);
