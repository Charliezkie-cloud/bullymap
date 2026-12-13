import 'package:bullymap/core/services/pip_service.dart';
import 'package:bullymap/features/home/controllers/navigation_controller.dart';
import 'package:bullymap/widgets/app_bottom_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class MainNavigationScaffold extends StatelessWidget {
  // Constants
  final StatefulNavigationShell navigationShell;
  
  const MainNavigationScaffold({
    super.key,
    required this.navigationShell,
  });

  // Methods
  void _onDestinationSelected(int index) {
    // Re-tapping the active tab should only pop its stack. Going to the
    // branch's initial location rebuilds it instead, which reloads the Home
    // map and leaves MapController without a map, so recenter stops working.
    final branch = navigationShell.route.branches[index];
    navigationShell.goBranch(
      index,
      initialLocation:
          index == navigationShell.currentIndex &&
          (branch.navigatorKey.currentState?.canPop() ?? false),
    );
  }

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PipService.isInPipMode,
      builder: (context, isInPipMode, _) {
        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: isInPipMode
              ? null
              : ValueListenableBuilder<bool>(
                  valueListenable: NavigationController.isNavigating,
                  builder: (context, isNavigating, _) => AppBottomNavigation(
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: _onDestinationSelected,
                    isVisible: !isNavigating,
                  ),
                ),
        );
      },
    );
  }
}