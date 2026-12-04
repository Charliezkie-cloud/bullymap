import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'category_chips.dart';
import 'directions_panels.dart';
import 'map_controls.dart';
import 'map_search_bar.dart';
import 'map_state.dart';
import 'map_tokens.dart';
import 'place_bottom_sheet.dart';

/// Reference screen: one Mapbox map, overlays swapped by MapMode.
///
/// Verify Mapbox calls against the installed mapbox_maps_flutter version.
/// Replace the TODOs with the app's real search, routing and navigation logic.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  MapboxMap? _map;

  /// Sheet height as a fraction of the screen; drives control positions
  /// without rebuilding the map or the whole screen.
  final _sheetExtent = ValueNotifier<double>(MapTokens.sheetPeek);

  @override
  void dispose() {
    _sheetExtent.dispose();
    super.dispose();
  }

  Future<void> _onMapCreated(MapboxMap map) async {
    _map = map;
    await map.compass.updateSettings(CompassSettings(enabled: false));
    await map.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
    await map.location.updateSettings(LocationComponentSettings(
      enabled: true,
      pulsingEnabled: true,
    ));
  }

  Future<void> _goToMyLocation() async {
    // Ask for permission only when the user taps the button.
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      // TODO: show a snackbar; for deniedForever offer Geolocator.openAppSettings().
      return;
    }
    final pos = await Geolocator.getCurrentPosition();
    await _map?.flyTo(
      CameraOptions(
        center: Point(coordinates: Position(pos.longitude, pos.latitude)),
        zoom: 16,
      ),
      MapAnimationOptions(duration: 800),
    );
    ref.read(locationButtonProvider.notifier).cycle();
  }

  Future<void> _focusPlace(Place place) async {
    final screenHeight = MediaQuery.sizeOf(context).height;
    await _map?.flyTo(
      CameraOptions(
        center: Point(coordinates: Position(place.lng, place.lat)),
        zoom: 16,
        // Shift the visual center above the peeking sheet.
        padding: MbxEdgeInsets(
          top: 0,
          left: 0,
          bottom: screenHeight * MapTokens.sheetPeek,
          right: 0,
        ),
      ),
      MapAnimationOptions(duration: 700),
    );
  }

  void _selectPlace(Place place) {
    ref.read(selectedPlaceProvider.notifier).select(place);
    ref.read(mapModeProvider.notifier).set(MapMode.placeDetail);
    _focusPlace(place);
  }

  void _setMode(MapMode mode) => ref.read(mapModeProvider.notifier).set(mode);

  void _back() {
    final mode = ref.read(mapModeProvider);
    switch (mode) {
      case MapMode.directionsPreview:
        _setMode(MapMode.placeDetail);
      case MapMode.placeDetail:
        ref.read(selectedPlaceProvider.notifier).select(null);
        _setMode(MapMode.explore);
      case MapMode.navigating:
        _setMode(MapMode.directionsPreview);
      case MapMode.explore:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(mapModeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // 1. The map. Stable key + no dependency on overlay state.
          MapWidget(
            key: const ValueKey('main-map'),
            styleUri: isDark ? MapboxStyles.DARK : MapboxStyles.MAPBOX_STREETS,
            cameraOptions: CameraOptions(
              center: Point(coordinates: Position(123.8854, 10.3157)),
              zoom: 13,
            ),
            onMapCreated: _onMapCreated,
          ),

          // 2. Right-side controls (follow the sheet, fade when it is large).
          _Controls(
            mode: mode,
            sheetExtent: _sheetExtent,
            onMyLocation: _goToMyLocation,
            onLayers: () {
              // TODO: show a layers bottom sheet (default / satellite / terrain).
            },
          ),

          // 3. Bottom surfaces per mode.
          if (mode == MapMode.placeDetail)
            Positioned.fill(child: _PlaceSheet(extent: _sheetExtent, onDirections: () => _setMode(MapMode.directionsPreview), onStart: () => _setMode(MapMode.navigating))),
          if (mode == MapMode.directionsPreview)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: RouteSummaryCard(
                duration: '18 min', // TODO: from routing response
                distance: '6.2 km',
                onStart: () => _setMode(MapMode.navigating),
              ),
            ),
          if (mode == MapMode.navigating)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: NavigationEtaBar(
                minutesLeft: '12 min', // TODO: from navigation progress
                distanceLeft: '4.1 km',
                arrival: '8:42 PM',
                onExit: () => _setMode(MapMode.explore),
              ),
            ),

          // 4. Top overlays per mode.
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _TopOverlay(mode: mode, onBack: _back, onSelectDemo: _selectPlace),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopOverlay extends ConsumerWidget {
  const _TopOverlay({
    required this.mode,
    required this.onBack,
    required this.onSelectDemo,
  });

  final MapMode mode;
  final VoidCallback onBack;
  final ValueChanged<Place> onSelectDemo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(selectedPlaceProvider);

    switch (mode) {
      case MapMode.explore:
      case MapMode.placeDetail:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: MapTokens.edge),
              child: MapSearchBar(
                hint: place?.name ?? 'Search here',
                leadingIcon:
                    mode == MapMode.placeDetail ? Icons.arrow_back : Icons.menu,
                onLeadingTap: mode == MapMode.placeDetail ? onBack : null,
                onTap: () {
                  // TODO: push full-screen search; call onSelectDemo(place) on result.
                },
              ),
            ),
            const SizedBox(height: 8),
            // Chips scroll edge to edge; they apply their own horizontal padding.
            CategoryChips(
              selectedId: ref.watch(selectedCategoryProvider),
              onSelected: (id) =>
                  ref.read(selectedCategoryProvider.notifier).toggle(id),
            ),
          ],
        );
      case MapMode.directionsPreview:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: MapTokens.edge),
          child: RoutePreviewHeader(
            originLabel: 'Your location',
            destinationLabel: place?.name ?? 'Destination',
            travelMode: ref.watch(travelModeProvider),
            onTravelModeChanged: (m) =>
                ref.read(travelModeProvider.notifier).set(m),
            onBack: onBack,
          ),
        );
      case MapMode.navigating:
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: MapTokens.edge),
          child: NavigationBanner(
            maneuverIcon: Icons.turn_left,
            distance: '300 m', // TODO: from navigation progress
            instruction: 'Turn left onto Osmeña Blvd',
          ),
        );
    }
  }
}

class _PlaceSheet extends ConsumerWidget {
  const _PlaceSheet({
    required this.extent,
    required this.onDirections,
    required this.onStart,
  });

  final ValueNotifier<double> extent;
  final VoidCallback onDirections;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(selectedPlaceProvider);
    if (place == null) return const SizedBox.shrink();

    return NotificationListener<DraggableScrollableNotification>(
      onNotification: (n) {
        extent.value = n.extent; // cheap: only the controls listen to this
        return false;
      },
      child: PlaceBottomSheet(
        place: place,
        onDirections: onDirections,
        onStart: onStart,
      ),
    );
  }
}

class _Controls extends ConsumerWidget {
  const _Controls({
    required this.mode,
    required this.sheetExtent,
    required this.onMyLocation,
    required this.onLayers,
  });

  final MapMode mode;
  final ValueNotifier<double> sheetExtent;
  final VoidCallback onMyLocation;
  final VoidCallback onLayers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final height = MediaQuery.sizeOf(context).height;
    final topInset = MediaQuery.paddingOf(context).top;
    final locState = ref.watch(locationButtonProvider);
    final showLayers = mode == MapMode.explore || mode == MapMode.placeDetail;

    return ValueListenableBuilder<double>(
      valueListenable: sheetExtent,
      builder: (context, extent, _) {
        final hasSheet = mode == MapMode.placeDetail;
        final bottomBase = switch (mode) {
          MapMode.placeDetail => extent * height,
          MapMode.directionsPreview => 120.0,
          MapMode.navigating => 110.0,
          MapMode.explore => 0.0,
        };
        final hidden = hasSheet && extent > 0.6;

        return Stack(
          children: [
            if (showLayers)
              Positioned(
                right: MapTokens.edge,
                top: topInset + 8 + MapTokens.searchBarHeight + 8 + MapTokens.chipHeight + 12,
                child: AnimatedOpacity(
                  duration: MapTokens.motion,
                  opacity: hidden ? 0 : 1,
                  child: IgnorePointer(
                    ignoring: hidden,
                    child: LayersButton(onPressed: onLayers),
                  ),
                ),
              ),
            Positioned(
              right: MapTokens.edge,
              bottom: bottomBase + 16 + MediaQuery.paddingOf(context).bottom * (hasSheet ? 0 : 1),
              child: AnimatedOpacity(
                duration: MapTokens.motion,
                opacity: hidden ? 0 : 1,
                child: IgnorePointer(
                  ignoring: hidden,
                  child: MyLocationButton(state: locState, onPressed: onMyLocation),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
