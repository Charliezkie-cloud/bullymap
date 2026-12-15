import 'package:flutter/foundation.dart';

class AdMobConfig {
  // Test units are used outside release builds so development never serves
  // live ads. Release units stay empty until AdMob registration is complete.
  static const _testBannerUnitIdAndroid = 'ca-app-pub-3940256099942544/9214589741';
  static const _testBannerUnitIdIos = 'ca-app-pub-3940256099942544/2435281174';

  static const _searchBannerUnitIdAndroid = '';
  static const _searchBannerUnitIdIos = '';
  static const _categoryBannerUnitIdAndroid = '';
  static const _categoryBannerUnitIdIos = '';
  static const _locationBannerUnitIdAndroid = '';
  static const _locationBannerUnitIdIos = '';

  static String? get searchBannerUnitId => _bannerUnitId(
    android: _searchBannerUnitIdAndroid,
    ios: _searchBannerUnitIdIos,
  );

  static String? get categoryBannerUnitId => _bannerUnitId(
    android: _categoryBannerUnitIdAndroid,
    ios: _categoryBannerUnitIdIos,
  );

  static String? get locationBannerUnitId => _bannerUnitId(
    android: _locationBannerUnitIdAndroid,
    ios: _locationBannerUnitIdIos,
  );

  static bool get hasConfiguredBanner =>
      searchBannerUnitId != null ||
      categoryBannerUnitId != null ||
      locationBannerUnitId != null;

  static String? _bannerUnitId({required String android, required String ios}) {
    if (kReleaseMode) {
      return switch (defaultTargetPlatform) {
        TargetPlatform.android => _testBannerUnitIdAndroid,
        TargetPlatform.iOS => _testBannerUnitIdIos,
        _ => null,
      };
    }

    final unitId = switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      _ => '',
    };
    return unitId.isEmpty ? null : unitId;
  }
}
