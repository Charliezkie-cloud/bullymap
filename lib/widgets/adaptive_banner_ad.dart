import 'dart:async';

import 'package:bullymap/core/services/admob_service.dart';
import 'package:bullymap/widgets/banner_ad_skeleton.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

class AdaptiveBannerAd extends StatefulWidget {
  // Constants
  final String? adUnitId;

  const AdaptiveBannerAd({super.key, required this.adUnitId});

  // Widget methods
  @override
  State<AdaptiveBannerAd> createState() => _AdaptiveBannerAdState();
}

class _AdaptiveBannerAdState extends State<AdaptiveBannerAd> {
  static const _minimumBannerWidth = 320;
  static const _maximumBannerHeight = 100;

  BannerAd? _ad;
  int? _layoutWidth;
  int? _requestedWidth;
  double? _adHeight;
  bool _isLoadingAd = false;
  int _requestGeneration = 0;

  // Methods
  void _onCanRequestAdsChanged() {
    if (!mounted) return;
    _maybeLoad();
  }

  void _updateLayoutWidth(int width) {
    if (_layoutWidth == width) return;

    _layoutWidth = width;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeLoad();
    });
  }

  void _maybeLoad() {
    if (!mounted) return;

    final adUnitId = widget.adUnitId;
    final width = _layoutWidth;
    final canLoad =
        AdMobService.canRequestAds.value &&
        adUnitId != null &&
        adUnitId.isNotEmpty &&
        width != null &&
        width >= _minimumBannerWidth;

    if (!canLoad) {
      _clearAd();
      return;
    }

    if (_ad != null && _requestedWidth == width) return;

    _loadAd(adUnitId, width);
  }

  void _loadAd(String adUnitId, int width) {
    final generation = ++_requestGeneration;
    final previousAd = _ad;
    final size = AdSize.getInlineAdaptiveBannerAdSize(
      width,
      _maximumBannerHeight,
    );
    final ad = BannerAd(
      size: size,
      adUnitId: adUnitId,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (loadedAd) {
          unawaited(_onAdLoaded(loadedAd, generation));
        },
        onAdFailedToLoad: (failedAd, error) {
          _onAdFailedToLoad(error, generation);
        },
      ),
    );

    setState(() {
      _ad = ad;
      _requestedWidth = width;
      _adHeight = null;
      _isLoadingAd = true;
    });

    if (previousAd != null) _disposeAfterFrame(previousAd);

    unawaited(_startLoad(ad, generation));
  }

  Future<void> _startLoad(BannerAd ad, int generation) async {
    try {
      await ad.load();
    } catch (error) {
      _handleLoadFailure(generation, 'Banner ad load failed: $error');
    }
  }

  Future<void> _onAdLoaded(Ad loadedAd, int generation) async {
    final ad = loadedAd as BannerAd;
    if (!mounted || generation != _requestGeneration) return;

    try {
      final size = await ad.getPlatformAdSize();
      if (!mounted || generation != _requestGeneration) return;

      if (size == null || size.height <= 0) {
        _handleLoadFailure(generation, 'Banner ad returned no size');
        return;
      }

      setState(() {
        _adHeight = size.height.toDouble();
        _isLoadingAd = false;
      });
    } catch (error) {
      _handleLoadFailure(generation, 'Banner ad size failed: $error');
    }
  }

  void _onAdFailedToLoad(LoadAdError error, int generation) {
    _handleLoadFailure(generation, 'Banner ad failed: ${error.message}');
  }

  void _handleLoadFailure(int generation, String message) {
    if (!mounted || generation != _requestGeneration) return;

    _requestGeneration++;
    final failedAd = _ad;
    _ad = null;
    _requestedWidth = null;
    _adHeight = null;
    _isLoadingAd = false;
    setState(() {});
    debugPrint(message);
    if (failedAd != null) _disposeAfterFrame(failedAd);
  }

  void _clearAd() {
    if (_ad == null && !_isLoadingAd) return;

    _requestGeneration++;
    final ad = _ad;
    _ad = null;
    _requestedWidth = null;
    _adHeight = null;
    _isLoadingAd = false;
    setState(() {});
    if (ad != null) _disposeAfterFrame(ad);
  }

  // AdWidget stays mounted until the next frame, so the ad is disposed after
  // that frame removes its platform view.
  void _disposeAfterFrame(BannerAd ad) {
    if (!mounted) {
      unawaited(ad.dispose());
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ad.dispose());
    });
  }

  // Widget methods
  @override
  void initState() {
    super.initState();
    AdMobService.canRequestAds.addListener(_onCanRequestAdsChanged);
    if (widget.adUnitId != null) {
      unawaited(AdMobService.initialize());
    }
  }

  @override
  void didUpdateWidget(covariant AdaptiveBannerAd oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adUnitId == widget.adUnitId) return;

    _requestGeneration++;
    final previousAd = _ad;
    _ad = null;
    _requestedWidth = null;
    _adHeight = null;
    _isLoadingAd = false;
    if (previousAd != null) _disposeAfterFrame(previousAd);

    if (widget.adUnitId != null) {
      unawaited(AdMobService.initialize());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeLoad();
      });
    }
  }

  @override
  void dispose() {
    _requestGeneration++;
    AdMobService.canRequestAds.removeListener(_onCanRequestAdsChanged);
    final ad = _ad;
    _ad = null;
    if (ad != null) unawaited(ad.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth.floor()
            : null;
        if (width == null) return const SizedBox.shrink();

        _updateLayoutWidth(width);

        if (_isLoadingAd) return const BannerAdSkeleton();

        final ad = _ad;
        final height = _adHeight;
        if (ad == null || height == null || _requestedWidth != width) {
          return const SizedBox.shrink();
        }

        return Align(
          alignment: Alignment.center,
          child: SizedBox(
            width: _requestedWidth?.toDouble() ?? width.toDouble(),
            height: height,
            child: AdWidget(ad: ad),
          ),
        );
      },
    );
  }
}
