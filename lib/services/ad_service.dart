import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../constants/app_info.dart';
import 'premium_manager.dart';

class AdService {
  static const String _androidBanner = 'ca-app-pub-6717135600615771/3804209403';

  // Google's own test ads. Tapping real ads while testing can get the ad
  // account flagged. The iPhone app has no ad number of its own yet, so it
  // shows test ads too.
  static const String _androidTestBanner = 'ca-app-pub-3940256099942544/9214589741';
  static const String _iosTestBanner = 'ca-app-pub-3940256099942544/2435281174';

  static String get bannerAdUnitId {
    if (defaultTargetPlatform == TargetPlatform.iOS) return _iosTestBanner;
    return kReleaseMode && !AppInfo.isTest ? _androidBanner : _androidTestBanner;
  }

  /// True once ads may be asked for. Banners wait for this.
  static final ValueNotifier<bool> ready = ValueNotifier(false);

  /// True where the law lets people change their answer about ads later, so
  /// Settings shows a row for it.
  static final ValueNotifier<bool> hasChoices = ValueNotifier(false);

  static bool _started = false;

  static bool get shouldShowAds => ready.value && !PremiumManager.isPremium;

  /// Runs behind the first screen, and never holds the app up. Asks for consent
  /// first where that is required (Europe and the UK).
  static Future<void> start() async {
    if (_started || PremiumManager.isPremium) return;
    _started = true;
    try {
      if (!await _mayAskForAds()) return;
      await MobileAds.instance.initialize();
      ready.value = true;
    } catch (e) {
      _started = false;
      debugPrint('Ads did not start: $e');
    }
  }

  static Future<bool> _mayAskForAds() async {
    final updated = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => updated.complete(true),
      (error) => updated.complete(false),
    );
    if (await updated.future.timeout(const Duration(seconds: 15), onTimeout: () => false)) {
      await ConsentForm.loadAndShowConsentFormIfRequired((error) {});
      hasChoices.value = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    }
    if (await ConsentInformation.instance.canRequestAds()) return true;
    // Google gives no answer until the consent message is set up in AdMob. Then
    // ads go on as before, but not where consent is needed.
    return !mayNeedConsent(PlatformDispatcher.instance.locale.countryCode, DateTime.now().timeZoneOffset) &&
        await ConsentInformation.instance.getConsentStatus() != ConsentStatus.required;
  }

  static const _consentCountries = {
    'AT', 'BE', 'BG', 'HR', 'CY', 'CZ', 'DK', 'EE', 'FI', 'FR', 'DE', 'GR', 'HU', 'IE', 'IT', 'LV', 'LT', 'LU', 'MT', //
    'NL', 'PL', 'PT', 'RO', 'SK', 'SI', 'ES', 'SE', 'IS', 'LI', 'NO', 'GB', 'CH',
  };

  /// A careful guess: the phone is set to one of these countries, or its clock
  /// is on European time.
  @visibleForTesting
  static bool mayNeedConsent(String? country, Duration clock) =>
      _consentCountries.contains(country) || (clock.inMinutes >= -60 && clock.inMinutes <= 180);

  static Future<void> showChoices() => ConsentForm.showPrivacyOptionsForm((error) {});
}
