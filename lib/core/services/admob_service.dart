import 'dart:async';

import 'package:bullymap/core/config/admob_config.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdMobService {
  // Notifiers
  static final ValueNotifier<bool> canRequestAds = ValueNotifier(false);
  static final ValueNotifier<bool> isPrivacyOptionsRequired = ValueNotifier(
    false,
  );

  static Future<void>? _initialization;
  static Future<void>? _mobileAdsInitialization;

  // Methods
  static Future<void> initialize() {
    if (!AdMobConfig.hasConfiguredBanner) return Future<void>.value();
    return _initialization ??= _initialize();
  }

  static Future<void> _initialize() async {
    final completer = Completer<void>();

    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () => unawaited(_handleConsentInfoUpdated(completer)),
        (error) {
          debugPrint('Ad consent update failed: ${error.message}');
          if (!completer.isCompleted) completer.complete();
        },
      );
    } catch (error) {
      debugPrint('Ad consent update error: $error');
      if (!completer.isCompleted) completer.complete();
    }

    await completer.future;
  }

  static Future<void> _handleConsentInfoUpdated(
    Completer<void> completer,
  ) async {
    try {
      await _refreshPrivacyOptionsRequirement();
      await ConsentForm.loadAndShowConsentFormIfRequired((formError) async {
        try {
          if (formError != null) {
            debugPrint('Consent form error: ${formError.message}');
          } else {
            await _refreshAdsEligibility();
          }
        } catch (error) {
          debugPrint('Consent form handling error: $error');
        } finally {
          if (!completer.isCompleted) completer.complete();
        }
      });
    } catch (error) {
      debugPrint('Consent form error: $error');
      if (!completer.isCompleted) completer.complete();
    }
  }

  static Future<bool> showPrivacyOptionsForm() async {
    if (!AdMobConfig.hasConfiguredBanner) return false;

    try {
      FormError? formError;
      await ConsentForm.showPrivacyOptionsForm((error) => formError = error);

      final error = formError;
      if (error != null) {
        debugPrint('Privacy options form error: ${error.message}');
      }

      await _refreshPrivacyOptionsRequirement();
      await _refreshAdsEligibility();
      return formError == null;
    } catch (error) {
      debugPrint('Privacy options form failed: $error');
      return false;
    }
  }

  static Future<void> _refreshPrivacyOptionsRequirement() async {
    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      isPrivacyOptionsRequired.value =
          status == PrivacyOptionsRequirementStatus.required;
    } catch (error) {
      debugPrint('Privacy options status failed: $error');
    }
  }

  static Future<void> _refreshAdsEligibility() async {
    if (!AdMobConfig.hasConfiguredBanner) {
      canRequestAds.value = false;
      return;
    }

    try {
      final canRequest = await ConsentInformation.instance.canRequestAds();
      if (!canRequest) {
        canRequestAds.value = false;
        return;
      }

      final initialization = _mobileAdsInitialization ??= MobileAds.instance
          .initialize()
          .then<void>((_) {});
      await initialization;
      canRequestAds.value = true;
    } catch (error) {
      _mobileAdsInitialization = null;
      canRequestAds.value = false;
      debugPrint('AdMob initialization failed: $error');
    }
  }
}
