import 'package:bullymap/app/routes.dart';
import 'package:bullymap/core/services/place_pin_bridge.dart';
import 'package:bullymap/data/models/saved_place.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Switches to the map tab and hands the place to the home screen.
///
/// Navigating to the home route can rebuild the shell, and with it the map
/// screen, while the intro route is still below it. Switching the shell branch
/// keeps the existing map alive so the place is pinned on the first try.
void openPlaceOnMap(BuildContext context, SavedPlace place) {
  final shell = StatefulNavigationShell.maybeOf(context);
  final homeBranch = shell?.route.branches.indexWhere(
    (branch) => branch.defaultRoute?.path == Routes.home,
  );

  if (shell != null && homeBranch != null && homeBranch >= 0) {
    shell.goBranch(homeBranch);
  } else {
    // Outside the shell the route is the only way to the map.
    GoRouter.of(context).go(Routes.home);
  }

  PlacePinBridge.request(place);
}
