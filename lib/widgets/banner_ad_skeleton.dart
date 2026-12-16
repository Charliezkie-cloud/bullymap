import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

const _skeletonRadius = BorderRadius.all(Radius.circular(12));
const _boneRadius = BorderRadius.all(Radius.circular(4));

class BannerAdSkeleton extends StatelessWidget {
  // Constants
  static const double _height = 60;

  const BannerAdSkeleton({super.key});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ExcludeSemantics(
      child: SkeletonizerConfig(
        data: SkeletonizerConfigData(brightness: theme.brightness),
        child: Skeletonizer.zone(
          child: Container(
            height: _height,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: _skeletonRadius,
            ),
            child: Row(
              children: [
                const Bone.square(
                  size: 40,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone(width: 140, height: 12, borderRadius: _boneRadius),
                      SizedBox(height: 6),
                      Bone(
                        width: double.infinity,
                        height: 10,
                        borderRadius: _boneRadius,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Bone(
                  width: 52,
                  height: 28,
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
