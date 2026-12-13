import 'package:bullymap/core/constants/app_assets.dart';
import 'package:bullymap/features/home/presentation/widgets/map_fab.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

class MapStyleButton extends StatelessWidget {
  final VoidCallback onPressed;

  const MapStyleButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return MapFab(
      tooltip: 'Map style',
      onPressed: onPressed,
      child: SvgPicture.asset(
        AppAssets.mapStyle,
        width: 22,
        height: 22,
        colorFilter: ColorFilter.mode(
          Theme.of(context).colorScheme.onSurface,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}
