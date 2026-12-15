import 'package:bullymap/features/home/controllers/navigation_controller.dart';
import 'package:bullymap/widgets/adaptive_banner_ad.dart';
import 'package:material_ui/material_ui.dart';

class HomeSheetBannerAd extends StatelessWidget {
  // Constants
  final String adUnitId;

  const HomeSheetBannerAd({super.key, required this.adUnitId});

  // Widget methods
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: NavigationController.isNavigating,
      builder: (context, isNavigating, _) {
        if (isNavigating) return const SizedBox.shrink();
        return AdaptiveBannerAd(adUnitId: adUnitId);
      },
    );
  }
}
