import 'package:material_ui/material_ui.dart';

class AppBottomNavigation extends StatefulWidget {
  // Constants
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool isVisible;

  const AppBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.isVisible,
  });

  @override
  State<AppBottomNavigation> createState() => _AppBottomNavigationState();
}

class _AppBottomNavigationState extends State<AppBottomNavigation>
    with SingleTickerProviderStateMixin {
  // Constants
  static const Duration _toggleDuration = Duration(milliseconds: 350);

  // States
  late final AnimationController _visibilityController;
  late final Animation<double> _heightFactor;

  // Widget methods
  @override
  void initState() {
    super.initState();
    _visibilityController = AnimationController(
      vsync: this,
      duration: _toggleDuration,
      value: widget.isVisible ? 1 : 0,
    );
    _heightFactor = CurvedAnimation(
      parent: _visibilityController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant AppBottomNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isVisible == oldWidget.isVisible) return;

    if (widget.isVisible) {
      _visibilityController.forward();
    } else {
      _visibilityController.reverse();
    }
  }

  @override
  void dispose() {
    _visibilityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return IgnorePointer(
      ignoring: !widget.isVisible,
      child: ExcludeSemantics(
        excluding: !widget.isVisible,
        // Shrinking the height factor slides the bar down out of the scaffold
        // slot, so the body grows into the space the bar frees.
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _heightFactor,
            builder: (context, child) {
              return Align(
                alignment: Alignment.topCenter,
                heightFactor: _heightFactor.value,
                child: child,
              );
            },
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: NavigationBar(
                    selectedIndex: widget.selectedIndex,
                    onDestinationSelected: widget.onDestinationSelected,

                    height: 68,
                    elevation: 3,
                    backgroundColor: colorScheme.surface,
                    indicatorColor: colorScheme.secondaryContainer,
                    indicatorShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),

                    labelBehavior:
                        NavigationDestinationLabelBehavior.alwaysShow,

                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home),
                        label: 'Home',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.person_outline),
                        selectedIcon: Icon(Icons.person),
                        label: 'Profile',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.settings_outlined),
                        selectedIcon: Icon(Icons.settings),
                        label: 'Settings',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
