import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class DelayedSkeleton extends StatefulWidget {
  // Constants
  final Widget child;
  final Duration delay;

  const DelayedSkeleton({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 200),
  });

  // Widget methods
  @override
  State<DelayedSkeleton> createState() => _DelayedSkeletonState();
}

class _DelayedSkeletonState extends State<DelayedSkeleton> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () => setState(() => _visible = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: _visible,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: widget.child,
    );
  }
}

class AppSkeleton extends StatelessWidget {
  // Constants
  final Widget child;

  const AppSkeleton({super.key, required this.child});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    // Resolve from the app theme, not the platform, so a forced light or dark
    // mode still gets the matching shimmer.
    return SkeletonizerConfig(
      data: SkeletonizerConfigData(brightness: Theme.of(context).brightness),
      child: Skeletonizer(child: child),
    );
  }
}
