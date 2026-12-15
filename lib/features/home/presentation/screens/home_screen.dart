import 'dart:async';

import 'package:bullymap/core/config/admob_config.dart';
import 'package:bullymap/core/services/location_service.dart';
import 'package:bullymap/core/services/pip_service.dart';
import 'package:bullymap/core/services/place_pin_bridge.dart';
import 'package:bullymap/data/models/saved_place.dart';
import 'package:bullymap/data/repositories/custom_location_repository.dart';
import 'package:bullymap/data/repositories/profile_repository.dart';
import 'package:bullymap/data/repositories/saved_place_repository.dart';
import 'package:bullymap/features/home/controllers/map_controller.dart';
import 'package:bullymap/features/home/controllers/map_style_controller.dart';
import 'package:bullymap/features/home/controllers/navigation_controller.dart';
import 'package:bullymap/features/home/data/services/location_search_service.dart';
import 'package:bullymap/features/home/data/models/location_suggestion.dart';
import 'package:bullymap/features/home/data/models/pinned_location.dart';
import 'package:bullymap/features/home/presentation/screens/advertise_location_screen.dart';
import 'package:bullymap/features/home/presentation/widgets/home_sheet_banner_ad.dart';
import 'package:bullymap/features/home/presentation/widgets/location_details_sheet.dart';
import 'package:bullymap/features/home/presentation/widgets/location_service_dialog.dart';
import 'package:bullymap/features/home/presentation/widgets/main_map.dart';
import 'package:bullymap/features/home/presentation/widgets/map_action_buttons.dart';
import 'package:bullymap/features/home/presentation/widgets/map_category_chips.dart';
import 'package:bullymap/features/home/presentation/widgets/map_category_result_sheet.dart';
import 'package:bullymap/features/home/presentation/widgets/map_search_bar.dart';
import 'package:bullymap/features/home/presentation/widgets/map_search_result_sheet.dart';
import 'package:bullymap/features/home/presentation/widgets/map_style_button.dart';
import 'package:bullymap/features/home/presentation/widgets/map_style_sheet.dart';
import 'package:bullymap/features/home/presentation/widgets/navigation_hud.dart';
import 'package:bullymap/features/home/presentation/widgets/navigation_pip_hud.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// Sheet snap points as a fraction of the screen height. The peek shows the
// sheet title only, half centers it, full covers the map but leaves the
// status bar clear.
const _sheetPeekSize = 0.18;
const _sheetHalfSize = 0.5;
const _sheetFullSize = 0.92;

// The search result sheet lays its header out in a Column, so its peek needs
// to stay tall enough that the header does not overflow.
const _searchSheetPeekSize = 0.26;

const _locationSnapSizes = <double>[
  0.0,
  _sheetPeekSize,
  _sheetHalfSize,
  _sheetFullSize,
];
const _searchSnapSizes = <double>[
  0.0,
  _searchSheetPeekSize,
  _sheetHalfSize,
  _sheetFullSize,
];

// The location sheet snaps through its scrollable's own drag handling, the
// search sheet snaps by hand in _onSheetDragEnd. Same duration keeps the two
// settle animations from feeling different.
const _sheetSnapDuration = Duration(milliseconds: 250);
const _sheetSlideDuration = Duration(milliseconds: 350);

// The top column already sits inside the safe area; 1.2x its height clears the
// status bar so no sliver of the search bar stays visible while navigating.
const _topOverlayHideOffset = Offset(0, -1.2);

class HomeScreen extends StatefulWidget {
  final String title;
  
  const HomeScreen({
    super.key,
    required this.title
  });

  @override
  State<StatefulWidget> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  // States
  List<LocationSuggestion> _searchResults = [];
  List<PinnedLocation> _categoryPlaces = [];
  PinnedLocation? _selectedLocation;

  // The compass is the only widget that needs the live bearing, so a notifier
  // keeps the camera listener from rebuilding the whole screen per frame.
  final ValueNotifier<double> _mapBearing = ValueNotifier(0);
  bool _isLoadingLocation = false;
  bool _wasKeyboardVisible = false;
  bool _isLoadingPlace = false;
  bool _showLocationSheet = false;
  bool _showSearchResults = false;
  bool _showCategoryResults = false;
  bool _isLocationSheetFromSearch = false;
  String? _selectedCategory;
  String? _categoryErrorMessage;
  bool _isSearchFocused = false;
  bool _hasLocalProfile = false;
  bool _isSelectedFavorite = false;
  bool _isFavoriteLoading = false;
  bool _isLocationServiceDialogOpen = false;

  final DraggableScrollableController _searchSheetController = DraggableScrollableController();
  final DraggableScrollableController _locationSheetController = DraggableScrollableController();

  // Methods
  Future<void> _onSearchResults(List<LocationSuggestion> results) async {
    if (_selectedCategory != null) {
      _onCategoryUnselected();
    }

    setState(() {
      _searchResults = results;
      _showSearchResults = true;
      _showCategoryResults = false;
      _categoryErrorMessage = null;
      _isLoadingPlace = false;
      _showLocationSheet = false;
    });

    _restoreSearchSheet();
    await _zoomOutToOverview();
  }

  Future<PinnedLocation?> _onLocationSelected(PinnedLocation location) async {
    final point = Point(coordinates: Position(location.longitude, location.latitude));
    final pinnedLocation = MapController.dropPin(point, location: location);

    // The viewport controller stays in FollowPuckViewportState after the
    // initial location fix, so map.easeTo alone gets overridden on the next
    // puck update. Move the controller to keep the pin in view.
    MapController.viewportController?.moveTo(
      CameraViewportState(center: point, zoom: 16),
      transition: const FlyViewportTransition(
        duration: Duration(milliseconds: 1000),
      ),
    );

    return pinnedLocation;
  }

  void _onMapPinned(PinnedLocation location) {
    setState(() {
      _selectedLocation = location;
      _showLocationSheet = true;
      _isLoadingPlace = false;
      _showSearchResults = false;
      _isSelectedFavorite = false;
      _isFavoriteLoading = false;
    });

    _restoreLocationSheet();
    unawaited(_refreshPlaceState(location));
  }

  void _onStartNavigation(PinnedLocation location) {
    setState(() {
      _showLocationSheet = false;
      _showSearchResults = false;
      _showCategoryResults = false;
      _categoryErrorMessage = null;
      _selectedCategory = null;
      _isLocationSheetFromSearch = false;
      _categoryPlaces = [];
    });

    MapController.clearCategoryPins();
    NavigationController.startNavigation(location);
  }

  Future<void> _onCall(PinnedLocation location) async {
    final phone = location.phone?.trim() ?? '';
    if (phone.isEmpty) return;

    var launched = false;
    try {
      launched = await launchUrl(Uri(scheme: 'tel', path: phone));
    } catch (error) {
      debugPrint('Phone launch failed: $error');
    }

    if (!mounted || launched) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the phone app.')),
    );
  }

  Future<void> _onCopyEmail(PinnedLocation location) async {
    final email = location.email?.trim() ?? '';
    if (email.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: email));
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Email address copied')));
  }

  Future<void> _onShare(PinnedLocation location) async {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;

    final text =
        '${location.name}\n'
        '${location.address}\n'
        'Latitude: ${location.latitude.toStringAsFixed(6)}\n'
        'Longitude: ${location.longitude.toStringAsFixed(6)}';

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: location.name,
          sharePositionOrigin: origin,
        ),
      );
    } catch (error) {
      debugPrint('Share failed: $error');
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not share this location.')),
      );
    }
  }

  // Arrival and exit both bring the map back to the pinned destination. The
  // details sheet is held back until the Arrived HUD is dismissed so the two
  // never stack on top of each other.
  void _onNavigationArrived() {
    if (!NavigationController.hasArrived.value) return;

    _flyToDestination();
  }

  void _onNavigationStopped() {
    if (NavigationController.isNavigating.value) return;

    final destination = NavigationController.activeDestination.value;
    if (destination == null) return;

    _flyToDestination();
    _openDestinationSheet(destination);
  }

  void _flyToDestination() {
    final destination = NavigationController.activeDestination.value;
    if (destination == null) return;

    final point = Point(
      coordinates: Position(destination.longitude, destination.latitude),
    );

    MapController.viewportController?.moveTo(
      CameraViewportState(center: point, zoom: 16),
      transition: const FlyViewportTransition(
        duration: Duration(milliseconds: 1000),
      ),
    );
  }

  void _openDestinationSheet(PinnedLocation destination) {
    if (!mounted || _showLocationSheet) return;

    setState(() {
      _selectedLocation = destination;
      _showLocationSheet = true;
      _showSearchResults = false;
      _isLoadingPlace = false;
      _isLocationSheetFromSearch = false;
      _isSelectedFavorite = false;
      _isFavoriteLoading = false;
    });

    _restoreLocationSheet();
    unawaited(_refreshPlaceState(destination));
  }

  Future<void> _refreshPlaceState(PinnedLocation location) async {
    bool hasProfile;
    try {
      hasProfile = await ProfileRepository.instance.getProfile() != null;
    } catch (error) {
      debugPrint('Profile check failed: $error');
      hasProfile = false;
    }

    if (!mounted || _selectedLocation != location) return;

    setState(() {
      _hasLocalProfile = hasProfile;
      _isSelectedFavorite = false;
    });

    if (!hasProfile) return;

    unawaited(_recordVisit(location));

    try {
      final isFavorite = await SavedPlaceRepository.instance.isFavorite(
        latitude: location.latitude,
        longitude: location.longitude,
      );
      if (!mounted || _selectedLocation != location) return;
      setState(() => _isSelectedFavorite = isFavorite);
    } catch (error) {
      debugPrint('Favorite status load failed: $error');
    }
  }

  Future<void> _recordVisit(PinnedLocation location) async {
    try {
      await SavedPlaceRepository.instance.recordVisit(
        name: location.name,
        latitude: location.latitude,
        longitude: location.longitude,
        address: location.address,
        phone: location.phone,
        email: location.email,
        logoUrl: location.logoUrl,
        isCustomLocation: location.isCustomLocation,
      );
    } catch (error) {
      debugPrint('History save failed: $error');
    }
  }

  Future<void> _onToggleFavorite(PinnedLocation location) async {
    if (_isFavoriteLoading) return;

    setState(() => _isFavoriteLoading = true);

    try {
      final isFavorite = await SavedPlaceRepository.instance.toggleFavorite(
        name: location.name,
        latitude: location.latitude,
        longitude: location.longitude,
        address: location.address,
        phone: location.phone,
        email: location.email,
        logoUrl: location.logoUrl,
        isCustomLocation: location.isCustomLocation,
      );

      if (!mounted) return;

      if (isFavorite == null) {
        setState(() {
          _hasLocalProfile = false;
          _isSelectedFavorite = false;
        });
        _showSnackBar('Set up your profile to save favorites.');
        return;
      }

      setState(() => _isSelectedFavorite = isFavorite);
      _showSnackBar(
        isFavorite ? 'Added to favorites' : 'Removed from favorites',
      );
    } catch (error) {
      debugPrint('Favorite update failed: $error');
      if (!mounted) return;
      _showSnackBar("Couldn't update favorites. Please try again.");
    } finally {
      if (mounted) {
        setState(() => _isFavoriteLoading = false);
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _onLocationServiceChanged() {
    if (!mounted || LocationService.isServiceEnabled.value) return;

    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || LocationService.isServiceEnabled.value) return;

        unawaited(_showLocationServiceDialog());
      })
      ..scheduleFrame();
  }

  Future<void> _showLocationServiceDialog() async {
    if (_isLocationServiceDialogOpen) return;

    _isLocationServiceDialogOpen = true;
    await showLocationServiceDialog(context);
    _isLocationServiceDialogOpen = false;
  }

  void _showLocationPermissionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Location Permission Required'),
          content: const Text(
            'BullyMap needs access to your location to show your '
            'current position on the map. Please enable location '
            'permission in your application settings.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(context);
                await openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }

  void _onPinLoading() {
    setState(() {
      _showLocationSheet = true;
      _showCategoryResults = false;
      _categoryErrorMessage = null;
      _isLoadingPlace = true;
      _selectedLocation = null;
      _isLocationSheetFromSearch = false;
    });

    _restoreLocationSheet();
  }

  void _onHoldPinLoading() {
    if (_selectedCategory != null) {
      _onCategoryUnselected();
    }

    _onPinLoading();
  }

  Future<void> _restoreCategoryPins() async {
    if (_categoryPlaces.isEmpty) return;

    await MapController.dropCategoryPins(
      _categoryPlaces,
      onPinTapped: (location) async {
        _isLocationSheetFromSearch = true;
        await MapController.clearCategoryPins();
        final pinnedLocation = await _onLocationSelected(location);
        if (!mounted || pinnedLocation == null) return;
        _onMapPinned(pinnedLocation);
      },
    );
  }

  Future<void> _onCloseLocationSheet() async {
    // The controller notifies on every size change, so the snap to 0 after a
    // drag calls this again; without the guard the second call would also
    // close the search results it just reopened.
    if (!_showLocationSheet) return;

    final restoreSearchResults = _isLocationSheetFromSearch;

    setState(() {
      _showLocationSheet = false;
      _showSearchResults = restoreSearchResults;
      _isLocationSheetFromSearch = false;
    });

    if (restoreSearchResults) {
      _restoreSearchSheet();
      await _zoomOutToOverview();
      if (_selectedCategory != null && _categoryPlaces.isNotEmpty) {
        await _restoreCategoryPins();
      }
    }

    await MapController.clearPin();
  }

  void _onSearchFocusChanged(bool hasFocus) {
    setState(() {
      _isSearchFocused = hasFocus;
      if (hasFocus) {
        _showSearchResults = false;
        _showLocationSheet = false;
      }
    });
  }

  // Runs on every camera change, so it stays allocation-free and never calls
  // setState. The event already carries the camera state.
  void _onCameraChanged(CameraChangedEventData data) {
    _mapBearing.value = data.cameraState.bearing.toDouble();
  }

  void _onPipModeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _onSearchResultTapped(LocationSuggestion suggestion) async {
    final openedFromSearchResults = _showSearchResults;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _showSearchResults = false);

    if (_selectedCategory != null) {
      _onCategoryUnselected();
    }

    _onPinLoading();
    _isLocationSheetFromSearch = openedFromSearchResults;

    try {
      final location = await LocationSearchService.retrieve(suggestion.mapboxId);
      if (!mounted) return;

      final pinnedLocation = await _onLocationSelected(location);
      if (!mounted || pinnedLocation == null) return;

      _onMapPinned(pinnedLocation);
    } catch (e) {
      debugPrint('Retrieve error: $e');
      if (!mounted) return;

      setState(() {
        _showLocationSheet = false;
        _isLoadingPlace = false;
        _isLocationSheetFromSearch = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load place. Try again.')),
      );
    }
  }

  Future<void> _onCategorySelected(MapCategory category) async {
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _selectedCategory = category.label;
      _showLocationSheet = false;
      _showSearchResults = true;
      _showCategoryResults = true;
      _isLoadingPlace = true;
      _categoryErrorMessage = null;
      _categoryPlaces = [];
    });

    _restoreSearchSheet();
    await _zoomOutToOverview();
    await MapController.clearCategoryPins();
    await _loadCategoryLocations();
  }

  Future<void> _onLocalCategoryPlaceSelected(
    MapCategory category,
    PinnedLocation place,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _selectedCategory = category.label;
      _showSearchResults = false;
      _showCategoryResults = true;
      _showLocationSheet = false;
      _isLoadingPlace = true;
      _categoryErrorMessage = null;
      _categoryPlaces = [];
      _isLocationSheetFromSearch = true;
    });

    await _loadCategoryLocations();
    if (!mounted) return;

    await _onCategoryLocationTapped(place);
  }

  Future<void> _loadCategoryLocations() async {
    final category = _selectedCategory;
    if (category == null) return;

    try {
      final locations = await CustomLocationRepository.instance
          .getLocationsByCategory(category);
      if (!mounted || _selectedCategory != category) return;

      final cameraState = await MapController.map.value?.getCameraState();
      final center = cameraState?.center.coordinates;
      final centerLat = center?.lat.toDouble();
      final centerLng = center?.lng.toDouble();

      if (centerLat != null && centerLng != null) {
        locations.sort(
          (a, b) => _distanceSquared(a, centerLat, centerLng).compareTo(
            _distanceSquared(b, centerLat, centerLng),
          ),
        );
      }

      if (!mounted || _selectedCategory != category) return;

      setState(() {
        _categoryPlaces = locations;
        _isLoadingPlace = false;
        _categoryErrorMessage = null;
      });
      await _restoreCategoryPins();
    } catch (e) {
      debugPrint('Category locations error: $e');
      if (!mounted || _selectedCategory != category) return;

      setState(() {
        _categoryPlaces = [];
        _isLoadingPlace = false;
        _categoryErrorMessage = "Couldn't load partner locations.";
      });
    }
  }

  // Squared degree distance is enough to order the small partner list; no
  // precise distance is shown, so a haversine calculation is unnecessary.
  double _distanceSquared(
    PinnedLocation location,
    double latitude,
    double longitude,
  ) {
    final lat = location.latitude - latitude;
    final lng = location.longitude - longitude;
    return lat * lat + lng * lng;
  }

  Future<void> _reloadSelectedCategory() async {
    if (!mounted || _selectedCategory == null) return;

    setState(() {
      _isLoadingPlace = true;
      _categoryErrorMessage = null;
    });
    await _loadCategoryLocations();
  }

  Future<void> _onCategoryLocationTapped(PinnedLocation location) async {
    setState(() {
      _showSearchResults = false;
      _isLocationSheetFromSearch = true;
    });

    await MapController.clearCategoryPins();

    final pinnedLocation = await _onLocationSelected(location);
    if (!mounted || pinnedLocation == null) return;

    _onMapPinned(pinnedLocation);
  }

  void _onPlacePinRequested() {
    final request = PlacePinBridge.take();
    if (request == null || !mounted) return;

    unawaited(_openSavedPlace(request.place));
  }

  // Reuses the search-selection flow so a place opened from the profile lists
  // gets the same pin, camera move, visit record and details sheet as one
  // picked on the map.
  Future<void> _openSavedPlace(SavedPlace place) async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (_selectedCategory != null) _onCategoryUnselected();

    final location = PinnedLocation(
      name: place.name,
      address: place.address ?? '',
      latitude: place.latitude,
      longitude: place.longitude,
      phone: place.phone,
      email: place.email,
      logoUrl: place.logoUrl,
      isCustomLocation: place.isCustomLocation,
    );

    final pinnedLocation = await _onLocationSelected(location);
    if (!mounted || pinnedLocation == null) return;

    setState(() {
      _isLocationSheetFromSearch = false;
      _isLoadingPlace = false;
    });

    _onMapPinned(pinnedLocation);
  }

  Future<void> _onAdvertisePressed() async {
    final category = _selectedCategory;
    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Advertise your location'),
          content: const Text(
            'Partner locations appear in the category chips. Submit your '
            'business details to add it to this device.\n\n'
            'Questions? Use Settings > Send feedback.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

    if (shouldContinue != true || !mounted) return;

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => AdvertiseLocationScreen(
          initialCategory: category,
          onSubmit: _saveAdvertisedLocation,
        ),
      ),
    );

    if (saved != true || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Your location was added.')),
    );
    await _reloadSelectedCategory();
  }

  Future<void> _saveAdvertisedLocation(AdvertiseLocationValues values) async {
    await CustomLocationRepository.instance.insertCustomLocation(
      name: values.name,
      category: values.category,
      latitude: values.latitude,
      longitude: values.longitude,
      email: values.email,
      address: values.address,
      phone: values.phone,
      logoUrl: values.logoUrl,
    );
  }

  void _onCategoryUnselected() {
    setState(() {
      _selectedCategory = null;
      _showSearchResults = false;
      _showCategoryResults = false;
      _categoryErrorMessage = null;
      _isLoadingPlace = false;
      _categoryPlaces = [];
    });
    MapController.clearCategoryPins();
  }

  void _onMapStyleSelected(MapStyleOption option) {
    MapStyleController.select(option);
    MapController.updateMapTheme();
  }

  void _onMapStylePressed() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (context) => MapStyleSheet(onSelected: _onMapStyleSelected),
    );
  }

  void _onCloseSearchResults() {
    if (!_showSearchResults) return;

    final category = _selectedCategory;

    setState(() => _showSearchResults = false);

    if (category == null) return;

    // Clearing the category swaps the sheet content, so clearing it now would
    // slide the search result sheet out instead of the category one. Clear it
    // after the slide, unless the sheet was reopened meanwhile.
    Future.delayed(_sheetSlideDuration, () {
      if (!mounted || _showSearchResults || _selectedCategory != category) {
        return;
      }

      _onCategoryUnselected();
    });
  }

  Future<void> _onRecenter() async {
    setState(() => _isLoadingLocation = true);

    try {
      await MapController.goToCurrentLocation();
    } catch (e) {
      debugPrint('Location error: $e');

      if (!mounted) return;

      _showLocationPermissionDialog();
    } finally {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
      }
    }
  }

  Future<void> _onCompassPressed() async {
    final map = MapController.map.value;

    if (map == null) return;

    await map.easeTo(
      CameraOptions(bearing: 0),
      MapAnimationOptions(duration: 500)
    );
  }

  // Matches the zoom the map uses to show the result pins, so going back from
  // a place returns the same overview the user searched from.
  Future<void> _zoomOutToOverview() async {
    final map = MapController.map.value;
    final controller = MapController.viewportController;

    if (map == null || controller == null) return;

    final cameraState = await map.getCameraState();

    controller.moveTo(
      CameraViewportState(center: cameraState.center, zoom: 14.0),
      transition: const FlyViewportTransition(
        duration: Duration(milliseconds: 1000),
      ),
    );
  }

  // Widget methods
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PipService.isInPipMode.addListener(_onPipModeChanged);
    PlacePinBridge.pending.addListener(_onPlacePinRequested);
    // A request can arrive before this screen is mounted, e.g. when the map
    // tab is created by the same navigation that opened the place.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _onPlacePinRequested(),
    );
    NavigationController.isNavigating.addListener(_onNavigationStopped);
    NavigationController.hasArrived.addListener(_onNavigationArrived);
    LocationService.isServiceEnabled.addListener(_onLocationServiceChanged);
    unawaited(LocationService.watchServiceStatus());
    _searchSheetController.addListener(_onSearchSheetChanged);
    _locationSheetController.addListener(_onLocationSheetChanged);
  }

  void _onSearchSheetChanged() {
    if (_searchSheetController.isAttached && _searchSheetController.size <= 0.05) {
      _onCloseSearchResults();
    }
  }

  void _onLocationSheetChanged() {
    if (_locationSheetController.isAttached && _locationSheetController.size <= 0.05) {
      _onCloseLocationSheet();
    }
  }

  // The sheets stay mounted behind the slide animation, so they keep whatever
  // size the user last dragged them to. Reset to peek so every open starts
  // from the peek instead of that previous size.
  // The reset waits for the frame because the sheet only attaches its scroll
  // controller when the current content is scrollable. On a closed sheet the
  // previous content can be a non-scrollable message, which leaves the
  // controller detached and the reset without effect.
  void _restoreSearchSheet() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_searchSheetController.isAttached) return;

      _searchSheetController.jumpTo(_searchSheetPeekSize);
    });
  }

  void _restoreLocationSheet() {
    if (!_locationSheetController.isAttached) return;

    _locationSheetController.jumpTo(_sheetPeekSize);
  }

  // The header sits outside the sheet's scrollable, so drags there need to
  // resize the sheet by hand.
  void _onSheetDragUpdate(
    DraggableScrollableController controller,
    double delta, {
    required double max,
  }) {
    if (!controller.isAttached) return;

    final height = MediaQuery.sizeOf(context).height;
    final next = (controller.size - delta / height).clamp(0.0, max);
    controller.jumpTo(next.toDouble());
  }

  void _onSheetDragEnd(
    DraggableScrollableController controller,
    List<double> snapSizes,
  ) {
    if (!controller.isAttached) return;

    final size = controller.size;
    final nearest = snapSizes.reduce(
      (a, b) => (size - a).abs() <= (size - b).abs() ? a : b,
    );

    // The sheet animates the snap after a drag on its scrollable; a jump here
    // would make the same release teleport when the drag started on a header.
    controller.animateTo(
      nearest,
      duration: _sheetSnapDuration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _mapBearing.dispose();
    _searchSheetController.removeListener(_onSearchSheetChanged);
    _locationSheetController.removeListener(_onLocationSheetChanged);
    _searchSheetController.dispose();
    _locationSheetController.dispose();
    PipService.isInPipMode.removeListener(_onPipModeChanged);
    PlacePinBridge.pending.removeListener(_onPlacePinRequested);
    NavigationController.isNavigating.removeListener(_onNavigationStopped);
    NavigationController.hasArrived.removeListener(_onNavigationArrived);
    LocationService.isServiceEnabled.removeListener(_onLocationServiceChanged);
    unawaited(LocationService.stopWatchingServiceStatus());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(LocationService.refreshServiceStatus());
    }
  }

  @override
  void didChangeMetrics() {
    final isKeyboardVisible = View.of(context).viewInsets.bottom > 0;

    if (_wasKeyboardVisible && !isKeyboardVisible) {
      FocusManager.instance.primaryFocus?.unfocus();
    }

    _wasKeyboardVisible = isKeyboardVisible;
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final isInPipMode = PipService.isInPipMode.value;
    final searchBannerUnitId = AdMobConfig.searchBannerUnitId;
    final categoryBannerUnitId = AdMobConfig.categoryBannerUnitId;
    final locationBannerUnitId = AdMobConfig.locationBannerUnitId;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: .expand,
        children: [
          Positioned.fill(
            child: MainMap(
              onPermissionPermanentlyDenied: _showLocationPermissionDialog,
              onCameraChanged: _onCameraChanged,
              onPinLoading: _onHoldPinLoading,
              onMapPinned: _onMapPinned,
            )
          ),

          if (!isInPipMode) SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ValueListenableBuilder<bool>(
                valueListenable: NavigationController.isNavigating,
                child: RepaintBoundary(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 12, left: 16, right: 16),
                        child: MapSearchBar(
                          onSuggestionSelected: _onSearchResultTapped,
                          onSearchResults: _onSearchResults,
                          onSearchFocusChanged: _onSearchFocusChanged,
                          onCategorySearchSubmitted: _onCategorySelected,
                          onLocalSuggestionSelected:
                              _onLocalCategoryPlaceSelected,
                          isSheetOpen: _showSearchResults || _showLocationSheet,
                        ),
                      ),
                      RepaintBoundary(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: (!_isSearchFocused && !_showLocationSheet)
                              ? Column(
                                  key: const ValueKey('chips_visible'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(height: 8),
                                    MapCategoryChips(
                                      selectedCategory: _selectedCategory,
                                      onCategorySelected: _onCategorySelected,
                                      onCategoryUnselected: _onCategoryUnselected,
                                    ),
                                    const SizedBox(height: 8),
                                    Padding(
                                      padding: const EdgeInsets.only(right: 16),
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: MapStyleButton(onPressed: _onMapStylePressed),
                                      ),
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(key: ValueKey('chips_hidden')),
                        ),
                      ),
                    ],
                  ),
                ),
                builder: (context, isNavigating, child) {
                  return AnimatedSlide(
                    duration: _sheetSlideDuration,
                    curve: Curves.easeInOutCubic,
                    offset: isNavigating ? _topOverlayHideOffset : Offset.zero,
                    child: IgnorePointer(ignoring: isNavigating, child: child),
                  );
                },
              ),
            ),
          ),

          if (!isInPipMode) Positioned(
            right: 16,
            bottom: keyboardHeight + 16,
            child: ValueListenableBuilder<bool>(
              valueListenable: NavigationController.isNavigating,
              child: RepaintBoundary(
                child: ValueListenableBuilder<double>(
                  valueListenable: _mapBearing,
                  builder: (context, bearing, _) => MapActionButtons(
                    onCompassPressed: _onCompassPressed,
                    onRecenterPressed: _onRecenter,
                    mapBearing: bearing,
                    showCompass: bearing.abs() > 0.5,
                    isLoadingLocation: _isLoadingLocation,
                  ),
                ),
              ),
              builder: (context, isNavigating, child) {
                final isHidden = isNavigating ||
                    _showLocationSheet ||
                    _showSearchResults;

                return AnimatedSlide(
                  duration: _sheetSlideDuration,
                  curve: Curves.easeInOutCubic,
                  offset: isHidden ? const Offset(1.5, 0) : Offset.zero,
                  child: IgnorePointer(ignoring: isHidden, child: child),
                );
              },
            ),
          ),

          // The sheet keeps its content through the close slide; the category
          // state clears once the slide ends in _onCloseSearchResults.
          if (!isInPipMode) AnimatedSlide(
            duration: _sheetSlideDuration,
            curve: Curves.easeInOutCubic,
            offset: _showSearchResults ? Offset.zero : const Offset(0, 1),
            child: IgnorePointer(
              ignoring: !_showSearchResults,
              child: GestureDetector(
                onVerticalDragUpdate: (details) => _onSheetDragUpdate(
                  _searchSheetController,
                  details.primaryDelta ?? 0,
                  max: _sheetFullSize,
                ),
                onVerticalDragEnd: (_) => _onSheetDragEnd(
                  _searchSheetController,
                  _searchSnapSizes,
                ),
                child: DraggableScrollableSheet(
                  controller: _searchSheetController,
                  initialChildSize: _searchSheetPeekSize,
                  minChildSize: 0.0,
                  maxChildSize: _sheetFullSize,
                  snap: true,
                  snapSizes: _searchSnapSizes,
                  builder: (context, scrollController) {
                    if (_showCategoryResults) {
                      return MapCategoryResultSheet(
                        title: _selectedCategory ?? 'Locations',
                        locations: _categoryPlaces,
                        isLoading: _isLoadingPlace,
                        errorMessage: _categoryErrorMessage,
                        scrollController: scrollController,
                        onClose: _onCloseSearchResults,
                        onRetry: _reloadSelectedCategory,
                        onSelected: _onCategoryLocationTapped,
                        onAdvertise: _onAdvertisePressed,
                        ad:
                            _showSearchResults &&
                                !_showLocationSheet &&
                                categoryBannerUnitId != null
                            ? HomeSheetBannerAd(
                                adUnitId: categoryBannerUnitId,
                              )
                            : null,
                      );
                    }

                    return MapSearchResultSheet(
                      suggestions: _searchResults,
                      isLoading: _isLoadingPlace,
                      scrollController: scrollController,
                      onClose: _onCloseSearchResults,
                      onSelected: _onSearchResultTapped,
                      ad:
                          _showSearchResults &&
                              !_showLocationSheet &&
                              searchBannerUnitId != null
                          ? HomeSheetBannerAd(
                              adUnitId: searchBannerUnitId,
                            )
                          : null,
                    );
                  },
                ),
              ),
            ),
          ),

          if (!isInPipMode) AnimatedSlide(
            duration: _sheetSlideDuration,
            curve: Curves.easeInOutCubic,
            offset: _showLocationSheet ? Offset.zero : const Offset(0, 1),
            child: IgnorePointer(
              ignoring: !_showLocationSheet,
              child: GestureDetector(
                onVerticalDragUpdate: (details) => _onSheetDragUpdate(
                  _locationSheetController,
                  details.primaryDelta ?? 0,
                  max: _sheetFullSize,
                ),
                onVerticalDragEnd: (_) => _onSheetDragEnd(
                  _locationSheetController,
                  _locationSnapSizes,
                ),
                child: DraggableScrollableSheet(
                  controller: _locationSheetController,
                  initialChildSize: _sheetPeekSize,
                  minChildSize: 0.0,
                  maxChildSize: _sheetFullSize,
                  snap: true,
                  snapSizes: _locationSnapSizes,
                  snapAnimationDuration: _sheetSnapDuration,
                  builder: (context, scrollController) {
                    final selectedLocation = _selectedLocation;

                    return LocationDetailsSheet(
                      location: selectedLocation,
                      isLoading: _isLoadingPlace,
                      scrollController: scrollController,
                      onClose: _onCloseLocationSheet,
                      onStartNavigation: _onStartNavigation,
                      onCall: _onCall,
                      onCopyEmail: _onCopyEmail,
                      onShare: _onShare,
                      isFavorite: _isSelectedFavorite,
                      isFavoriteLoading: _isFavoriteLoading,
                      onToggleFavorite:
                          selectedLocation == null || !_hasLocalProfile
                          ? null
                          : () => _onToggleFavorite(selectedLocation),
                      ad:
                          _showLocationSheet && locationBannerUnitId != null
                          ? HomeSheetBannerAd(
                              adUnitId: locationBannerUnitId,
                            )
                          : null,
                    );
                  },
                ),
              ),
            ),
          ),

          if (!isInPipMode) const NavigationHud(),
          if (isInPipMode) const NavigationPipHud(),
        ]
      )
    );
  }
}
