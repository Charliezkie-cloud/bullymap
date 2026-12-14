import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  // Notifiers
  static final ValueNotifier<bool> isServiceEnabled = ValueNotifier(true);

  // States
  static StreamSubscription<ServiceStatus>? _serviceStatusSubscription;

  // Methods
  static Future<void> watchServiceStatus() async {
    _serviceStatusSubscription ??= Geolocator.getServiceStatusStream().listen(
      (status) => isServiceEnabled.value = status == ServiceStatus.enabled,
      onError: (Object error) =>
          debugPrint('Location service status error: $error'),
    );

    await refreshServiceStatus();
  }

  static Future<void> refreshServiceStatus() async {
    try {
      isServiceEnabled.value = await Geolocator.isLocationServiceEnabled();
    } catch (error) {
      debugPrint('Location service status check failed: $error');
    }
  }

  static Future<void> stopWatchingServiceStatus() async {
    await _serviceStatusSubscription?.cancel();
    _serviceStatusSubscription = null;
  }

  static Future<Position> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    final lastKnown = await Geolocator.getLastKnownPosition();
    if (lastKnown != null) {
      return lastKnown;
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 3),
      ),
    );
  }
}
