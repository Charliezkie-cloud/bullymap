import 'package:bullymap/core/theme/theme_controller.dart';
import 'package:bullymap/features/home/controllers/map_controller.dart';
import 'package:bullymap/features/home/controllers/navigation_controller.dart';
import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

class MainMap extends StatefulWidget {
  // Constants
  final ValueChanged<PinnedLocation> onMapPinned;
  final VoidCallback onPermissionPermanentlyDenied;
  final VoidCallback onPinLoading;
  final OnCameraChangeListener onCameraChanged;

  const MainMap({
    super.key,
    required this.onPermissionPermanentlyDenied,
    required this.onCameraChanged,
    required this.onPinLoading,
    required this.onMapPinned,
  });

  // Widget methods
  @override
  State<StatefulWidget> createState() => _MainMapState();
}

class _MainMapState extends State<MainMap> with WidgetsBindingObserver {
  // Constants
  final ViewportController _viewportController = ViewportController();

  // States
  Brightness? _platformBrightness;
  bool _themeUpdateScheduled = false;
  late final String _initialStyleUri = MapController.resolveStyleUri();

  // Methods
  // Coalesces the platform-brightness and MediaQuery signals into one style
  // load; both fire for the same change, and each load resets annotations.
  void _applyMapTheme() {
    if (_themeUpdateScheduled) return;

    _themeUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _themeUpdateScheduled = false;

      if (!mounted) return;
      MapController.updateMapTheme();
    });
  }

  void _onMapCreated(MapboxMap map) {
    MapController.map.value = map;

    map.scaleBar.updateSettings(.new(enabled: false));
    map.compass.updateSettings(CompassSettings(enabled: false));
    map.addInteraction(LongTapInteraction.onMap(_onMapLongPressed));

    MapController.markStyleLoaded(_initialStyleUri);
    MapController.updateMapTheme();
    _requestLocationPermission();
  }

  Future<void> _onMapLongPressed(MapContentGestureContext context) async {
    if (NavigationController.isNavigating.value) return;

    HapticFeedback.mediumImpact();
    widget.onPinLoading();

    final location = await MapController.dropPin(context.point);

    if (!mounted || location == null) return;
    widget.onMapPinned(location);
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData _) => MapController.handleStyleLoaded();

  Future<void> _requestLocationPermission() async {
    final status = await MapController.requestLocationPermission();

    if (!mounted || !status.isPermanentlyDenied) return;
    widget.onPermissionPermanentlyDenied();
  }

  Future<void> _checkLocationPermission() => MapController.refreshLocationTracking();

  // Widget methods
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    ThemeController.themeMode.addListener(MapController.updateMapTheme);
    MapController.viewportController = _viewportController;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ThemeController.themeMode.removeListener(MapController.updateMapTheme);

    MapController.dispose();
    _viewportController.dispose();
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    _applyMapTheme();
  }

  // MediaQuery brightness always follows the effective app theme, so this
  // also catches system changes delivered while the app is backgrounded.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    if (_platformBrightness != null &&
        _platformBrightness != platformBrightness) {
      _applyMapTheme();
    }
    _platformBrightness = platformBrightness;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkLocationPermission();
      return;
    }

    // Android stops delivering foreground location once the app is fully
    // backgrounded, so a navigation left running would go stale.
    if (state == AppLifecycleState.paused &&
        defaultTargetPlatform == TargetPlatform.android &&
        NavigationController.isNavigating.value) {
      NavigationController.stopNavigation();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MapWidget(
      styleUri: _initialStyleUri,
      // The default SurfaceView surface can stay above the Flutter UI after the
      // app resumes, covering the active shell branch. A TextureView keeps the
      // map inside the Flutter view hierarchy so it hides with its branch.
      textureView: true,
      // HC, the plugin default, copies the whole view through a virtual display
      // every frame. TLHC keeps the map in the Flutter layer tree for the same
      // reason as textureView above, without that copy.
      // ignore: experimental_member_use
      androidHostingMode: AndroidPlatformViewHostingMode.TLHC_VD,
      viewport: CameraViewportState(zoom: 11, pitch: 0, bearing: 0),
      viewportController: _viewportController,
      onMapCreated: _onMapCreated,
      onStyleLoadedListener: _onStyleLoaded,
      onCameraChangeListener: widget.onCameraChanged
    );
  }
}
