import 'package:bullymap/data/models/saved_place.dart';
import 'package:flutter/foundation.dart';

/// A saved place waiting to be shown on the home map.
@immutable
class PlacePinRequest {
  const PlacePinRequest(this.place);

  final SavedPlace place;
}

/// Hands a place from another feature to the home map.
///
/// Each request is a fresh instance so tapping the same place twice still
/// notifies the home screen.
abstract final class PlacePinBridge {
  static final ValueNotifier<PlacePinRequest?> pending =
      ValueNotifier<PlacePinRequest?>(null);

  static void request(SavedPlace place) {
    pending.value = PlacePinRequest(place);
  }

  static PlacePinRequest? take() {
    final request = pending.value;
    pending.value = null;
    return request;
  }
}
