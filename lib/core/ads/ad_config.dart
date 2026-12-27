import 'package:flutter/foundation.dart';

/// AdMob identifiers for this app.
///
/// PLACEHOLDER STATE (2026-12-27): this app has no AdMob record yet, so
/// there are no real app/unit ids. Normal builds therefore run with ads
/// OFF (empty manifest id, SDK never initialised) and never fake an id.
///
/// The emulator-proof build passes `--dart-define=ADS_TEST=true` (and
/// `-PadsTest=true` for the manifest), which switches every placement to
/// Google's official TEST units so all five formats can be proven on the
/// exact release build. A store build must never ship with ADS_TEST.
///
/// When the owner creates the AdMob records (Android + iOS, 5 units each),
/// paste the real ids below, set ADMOB_APP_ID_ANDROID in
/// android/gradle.properties and ADMOB_APP_ID in ios/Flutter/AdMob.xcconfig,
/// and [isConfigured] turns true on its own.
///
/// Placements: banner above the compact bottom bar (collapses unfilled),
/// interstitial after a completed PDF export (capped), app-open on warm
/// resume only, native labelled in the saved-resumes list, rewarded to
/// unlock one premium template once. Pro removes all. Non-personalised
/// ads only: no ATT prompt, no tracking declaration.
class AdConfig {
  AdConfig._();

  /// Google's test publisher. Only the proof build may point at it.
  static const String testPublisher = 'ca-app-pub-3940256099942544';

  /// True only in the emulator-proof build.
  static const bool testMode = bool.fromEnvironment('ADS_TEST');

  // Real ids: none yet. Fill these in when the AdMob records exist.
  static const String androidAppId = '';
  static const String iosAppId = '';
  static const String androidBannerUnitId = '';
  static const String iosBannerUnitId = '';
  static const String androidRewardedUnitId = '';
  static const String iosRewardedUnitId = '';
  static const String androidInterstitialUnitId = '';
  static const String iosInterstitialUnitId = '';
  static const String androidAppOpenUnitId = '';
  static const String iosAppOpenUnitId = '';
  static const String androidNativeUnitId = '';
  static const String iosNativeUnitId = '';

  // Google's official test units (proof build only).
  static const String _testAndroidBanner =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testIosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testAndroidRewarded =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testIosRewarded =
      'ca-app-pub-3940256099942544/1712485313';
  static const String _testAndroidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testIosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';
  static const String _testAndroidAppOpen =
      'ca-app-pub-3940256099942544/9257395921';
  static const String _testIosAppOpen =
      'ca-app-pub-3940256099942544/5575463023';
  static const String _testAndroidNative =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _testIosNative = 'ca-app-pub-3940256099942544/3986624511';

  /// Non-personalised ads only, always (owner rule 2026-12-20).
  static bool nonPersonalized = true;

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String _pick(String real, String test) => testMode ? test : real;

  static String get bannerUnitId => isIos
      ? _pick(iosBannerUnitId, _testIosBanner)
      : _pick(androidBannerUnitId, _testAndroidBanner);
  static String get rewardedUnitId => isIos
      ? _pick(iosRewardedUnitId, _testIosRewarded)
      : _pick(androidRewardedUnitId, _testAndroidRewarded);
  static String get interstitialUnitId => isIos
      ? _pick(iosInterstitialUnitId, _testIosInterstitial)
      : _pick(androidInterstitialUnitId, _testAndroidInterstitial);
  static String get appOpenUnitId => isIos
      ? _pick(iosAppOpenUnitId, _testIosAppOpen)
      : _pick(androidAppOpenUnitId, _testAndroidAppOpen);
  static String get nativeUnitId => isIos
      ? _pick(iosNativeUnitId, _testIosNative)
      : _pick(androidNativeUnitId, _testAndroidNative);

  static bool get isConfigured =>
      testMode ||
      (isReal(androidAppId) &&
          isReal(iosAppId) &&
          isReal(androidBannerUnitId) &&
          isReal(iosBannerUnitId) &&
          isReal(androidRewardedUnitId) &&
          isReal(iosRewardedUnitId) &&
          isReal(androidInterstitialUnitId) &&
          isReal(iosInterstitialUnitId) &&
          isReal(androidAppOpenUnitId) &&
          isReal(iosAppOpenUnitId) &&
          isReal(androidNativeUnitId) &&
          isReal(iosNativeUnitId));

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');

  /// A real AdMob id: the publisher and unit shape, and not the test
  /// publisher.
  static bool isReal(String id) =>
      _shape.hasMatch(id) && !id.startsWith(testPublisher);
}
