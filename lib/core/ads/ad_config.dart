import 'package:flutter/foundation.dart';

/// AdMob identifiers for this app.
///
/// Real records exist (verified live 2026-12-27, admob_lookup run
/// 52113139461): 'airesumebuilder.atscv' Android + iOS, 5 units each,
/// approval ACTION_REQUIRED until store linking after publication.
///
/// The emulator-proof build passes `--dart-define=ADS_TEST=true` (and
/// `-PadsTest=true` for the manifest), which switches every placement to
/// Google's official TEST units so all five formats can be proven on the
/// exact release build. A store build must never ship with ADS_TEST.
///
/// Store linking after publication is a console step; until then the
/// records stay ACTION_REQUIRED and may not fill, which is why the proof
/// build uses test units.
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

  // Real ids for this app's own AdMob records (run 52113139461).
  static const String androidAppId = 'ca-app-pub-1953373847953177~3274666991';
  static const String iosAppId = 'ca-app-pub-1953373847953177~6009598435';
  static const String androidBannerUnitId = 'ca-app-pub-1953373847953177/3021270141';
  static const String iosBannerUnitId = 'ca-app-pub-1953373847953177/4249794201';
  static const String androidRewardedUnitId = 'ca-app-pub-1953373847953177/7367709269';
  static const String iosRewardedUnitId = 'ca-app-pub-1953373847953177/3690506520';
  static const String androidInterstitialUnitId = 'ca-app-pub-1953373847953177/2740314523';
  static const String iosInterstitialUnitId = 'ca-app-pub-1953373847953177/2896299603';
  static const String androidAppOpenUnitId = 'ca-app-pub-1953373847953177/3948795270';
  static const String iosAppOpenUnitId = 'ca-app-pub-1953373847953177/8276669127';
  static const String androidNativeUnitId = 'ca-app-pub-1953373847953177/6798319892';
  static const String iosNativeUnitId = 'ca-app-pub-1953373847953177/9589750799';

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
