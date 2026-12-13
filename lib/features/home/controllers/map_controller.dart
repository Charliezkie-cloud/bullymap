import 'dart:typed_data';

import 'package:bullymap/core/constants/app_assets.dart';
import 'package:bullymap/core/services/location_service.dart';
import 'package:bullymap/core/theme/theme_controller.dart';
import 'package:bullymap/core/utils/svg_utils.dart';
import 'package:bullymap/features/home/controllers/map_style_controller.dart';
import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/data/services/geocode_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

class MapController {
  // Constants
  static final ValueNotifier<MapboxMap?> map = ValueNotifier(null);
  static final ValueNotifier<Point?> pinnedPoint = ValueNotifier(null);
  static final Future<Uint8List> _pinImage = SvgUtils.svgToPng(
    AppAssets.mapPin,
    width: 32,
    height: 32,
  );
  static final Future<Uint8List> _navigationPuckImage = SvgUtils.svgToPng(
    AppAssets.navigationPuck,
    width: 28,
    height: 28,
  );

  // States
  static ViewportController? viewportController;
  static PointAnnotationManager? _pinManager;
  static PointAnnotation? _pin;
  static PointAnnotationManager? _categoryPinManager;
  static Cancelable? _categoryTapCancelable;
  static final Map<String, PinnedLocation> _categoryLocationMap = {};
  static int _geocodingRequestId = 0;
  static int _styleLoadId = 0;
  static bool _hasCenteredOnUser = false;
  static bool _recenterToggle = false;
  static String? _currentStyleUri;

  // Methods
  // The style the map should show. Resolved from the theme when the user has
  // not picked one, so a map can be created with the right style upfront.
  static String resolveStyleUri() {
    final themeMode = ThemeController.themeMode.value;
    final isDarkPlatformBrightness =
        themeMode == ThemeMode.system &&
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    final isDark = themeMode == .dark || isDarkPlatformBrightness;

    return MapStyleController.selectedStyleUri.value ??
        (isDark ? MapboxStyles.DARK : MapboxStyles.STANDARD);
  }

  // The style the map was created with, so updateMapTheme does not reload it.
  static void markStyleLoaded(String styleUri) => _currentStyleUri = styleUri;

  static void updateMapTheme() {
    final currentMap = map.value;
    if (currentMap == null) return;

    final nextStyle = resolveStyleUri();
    if (nextStyle == _currentStyleUri) return;

    _currentStyleUri = nextStyle;
    currentMap.loadStyleURI(nextStyle);
  }

  static Future<void> handleStyleLoaded() async {
    final currentMap = map.value;
    if (currentMap == null) return;

    final loadId = ++_styleLoadId;

    // A style load drops every annotation and leaves the managers created for
    // the previous style unable to delete them, so start over with new ones.
    _categoryTapCancelable?.cancel();
    _categoryTapCancelable = null;
    _categoryLocationMap.clear();
    _pin = null;
    _pinManager = null;
    _categoryPinManager = null;

    final manager = await currentMap.annotations.createPointAnnotationManager();
    if (loadId != _styleLoadId) return;
    _pinManager = manager;

    final point = pinnedPoint.value;
    if (point != null) {
      await _renderPin(point);
    }
  }

  static Future<PinnedLocation?> dropPin(
    Point point, {
    PinnedLocation? location,
  }) async {
    final requestId = ++_geocodingRequestId;
    final latitude = point.coordinates.lat.toDouble();
    final longitude = point.coordinates.lng.toDouble();

    pinnedPoint.value = point;

    await _renderPin(point);
    await map.value?.easeTo(
      CameraOptions(center: point, zoom: 16),
      MapAnimationOptions(duration: 300),
    );

    if (location != null) {
      return requestId == _geocodingRequestId ? location : null;
    }

    try {
      final resolvedLocation = await GeocodeService.reverseGeocode(
        latitude: latitude,
        longitude: longitude,
      );
      if (requestId != _geocodingRequestId) return null;

      return resolvedLocation ??
          PinnedLocation(
            name: 'Dropped pin',
            address: 'No address available',
            latitude: latitude,
            longitude: longitude,
          );
    } catch (error) {
      if (requestId != _geocodingRequestId) return null;

      debugPrint('Reverse geocoding failed: $error');
      return PinnedLocation(
        name: 'Dropped pin',
        address: 'Unable to retrieve address',
        latitude: latitude,
        longitude: longitude,
      );
    }
  }

  static Future<void> clearPin() async {
    final manager = _pinManager;
    final pin = _pin;

    _pin = null;
    pinnedPoint.value = null;

    if (manager == null || pin == null) return;

    try {
      await manager.delete(pin);
    } catch (error) {
      // A style load already dropped the annotation.
      debugPrint('Pin clear failed: $error');
    }
  }

  static Future<PermissionStatus> requestLocationPermission() async {
    var status = await Permission.locationWhenInUse.status;

    if (status.isDenied) {
      status = await Permission.locationWhenInUse.request();
    }

    if (status.isGranted) {
      await _enableLocationTracking();
    }

    return status;
  }

  static Future<void> refreshLocationTracking() async {
    final status = await Permission.locationWhenInUse.status;

    if (status.isGranted) {
      await _enableLocationTracking();
    }
  }

  static Future<void> _enableLocationTracking() async {
    final puckImage = await _navigationPuckImage;

    await map.value?.location.updateSettings(
      LocationComponentSettings(
        enabled: true,
        puckBearingEnabled: true,
        puckBearing: PuckBearing.HEADING,
        locationPuck: LocationPuck(
          locationPuck2D: LocationPuck2D(
            bearingImage: puckImage,
            shadowImage: Uint8List(0),
            topImage: Uint8List(0),
          ),
        ),
      ),
    );

    final controller = viewportController;
    if (controller == null || _hasCenteredOnUser) return;
    _hasCenteredOnUser = true;

    controller.moveTo(
      FollowPuckViewportState(
        zoom: 16,
        pitch: 0,
        bearing: FollowPuckViewportStateBearingConstant(0),
      ),
      transition: const DefaultViewportTransition(
        maxDuration: .new(seconds: 1),
      ),
    );
  }

  static Future<void> _renderPin(Point point) async {
    final manager = _pinManager;

    if (manager == null) return;

    final previousPin = _pin;
    _pin = null;

    if (previousPin != null) {
      try {
        await manager.delete(previousPin);
      } catch (error) {
        // A style load already dropped the annotation.
        debugPrint('Pin delete failed: $error');
      }
    }

    try {
      _pin = await manager.create(
        PointAnnotationOptions(
          geometry: point,
          image: await _pinImage,
          iconSize: 0.5,
          iconAnchor: IconAnchor.BOTTOM,
        ),
      );
    } catch (error) {
      // pinnedPoint keeps the location, so the pin is rebuilt on the next
      // style load instead of blocking the caller.
      debugPrint('Pin create failed: $error');
    }
  }

  static Future<void> goToCurrentLocation({
    double zoom = 16,
    double pitch = 0,
  }) async {
    final status = await Permission.locationWhenInUse.status;
    if (!status.isGranted) {
      final requestResult = await requestLocationPermission();
      if (!requestResult.isGranted) {
        throw Exception('Location permission not granted');
      }
    }

    final currentMap = map.value;
    final controller = viewportController;

    if (currentMap == null || controller == null) return;

    _recenterToggle = !_recenterToggle;
    controller.moveTo(
      FollowPuckViewportState(
        zoom: zoom + (_recenterToggle ? 0.0 : 0.0001),
        pitch: pitch,
        bearing: const FollowPuckViewportStateBearingConstant(0),
      ),
      transition: const DefaultViewportTransition(
        maxDuration: Duration(milliseconds: 600),
      ),
    );
  }

  static Future<void> zoomToCityOverview({double zoom = 12.5}) async {
    final currentMap = map.value;
    final controller = viewportController;
    if (currentMap == null) return;

    final position = await LocationService.getCurrentLocation();
    final point = Point(
      coordinates: Position(position.longitude, position.latitude),
    );

    if (controller != null) {
      controller.moveTo(
        CameraViewportState(center: point, zoom: zoom),
        transition: const FlyViewportTransition(
          duration: Duration(milliseconds: 1000),
        ),
      );
    } else {
      await currentMap.easeTo(
        CameraOptions(center: point, zoom: zoom),
        MapAnimationOptions(duration: 1000),
      );
    }
  }

  static Future<void> dropCategoryPins(
    List<PinnedLocation> locations, {
    void Function(PinnedLocation location)? onPinTapped,
  }) async {
    await clearCategoryPins();
    final currentMap = map.value;
    if (currentMap == null || locations.isEmpty) return;

    _categoryPinManager ??= await currentMap.annotations
        .createPointAnnotationManager();
    final manager = _categoryPinManager;
    if (manager == null) return;

    await manager.setIconAllowOverlap(true);
    final pinImg = await _pinImage;

    final options = locations.map((loc) {
      return PointAnnotationOptions(
        geometry: Point(coordinates: Position(loc.longitude, loc.latitude)),
        image: pinImg,
        iconSize: 0.5,
        iconAnchor: IconAnchor.BOTTOM,
      );
    }).toList();

    final annotations = await manager.createMulti(options);
    for (var i = 0; i < annotations.length && i < locations.length; i++) {
      final annotation = annotations[i];
      if (annotation != null) {
        _categoryLocationMap[annotation.id] = locations[i];
      }
    }

    if (onPinTapped != null) {
      _categoryTapCancelable = manager.tapEvents(
        onTap: (annotation) {
          final loc = _categoryLocationMap[annotation.id];
          if (loc != null) {
            onPinTapped(loc);
          }
        },
      );
    }
  }

  static Future<void> clearCategoryPins() async {
    _categoryTapCancelable?.cancel();
    _categoryTapCancelable = null;
    _categoryLocationMap.clear();
    final manager = _categoryPinManager;
    if (manager != null) {
      await manager.deleteAll();
    }
  }

  static void dispose() {
    clearCategoryPins();
    _categoryPinManager = null;
    map.value = null;
    pinnedPoint.value = null;
    viewportController = null;
    _pinManager = null;
    _pin = null;
    _currentStyleUri = null;
    _geocodingRequestId++;
    _styleLoadId++;
    _hasCenteredOnUser = false;
    _recenterToggle = false;
  }
}
