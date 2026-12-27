/// Central app configuration. All app-wide values flow through here;
/// nothing is hardcoded in widgets.
class AppConfig {
  AppConfig._();

  static const String packageName = 'com.roidnet.airesumebuilder.atscv';
  static const String packageSuffix = 'airesumebuilder.atscv';
  static const String appNameEn = 'AI Resume Builder: ATS CV';
  static const String appNameAr = 'منشئ السيرة الذاتية ATS';
  static const String developerName = 'RoidNet';

  static String get website =>
      'https://roidnet.com/?utm_source=$packageSuffix';
  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';
  static const String appStoreId = '6741753198';
  static String get appStoreUrl =>
      'https://apps.apple.com/app/id$appStoreId?utm_source=$packageSuffix';
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';

  static const String supportEmail = 'info@roidnet.com';

  /// In-app contact (owner rules 2026-12-15/18): Arabic UI gets a WhatsApp
  /// button on the owner's Syrian number, never shown as text, with the
  /// development-services message. English UI leads with support email;
  /// WhatsApp is secondary in settings with an app-support message.
  static const String whatsappNumber = '963933025098';

  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appNameAr : appNameEn;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق $appName وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I need help with the $appName app.';
    return 'https://wa.me/$whatsappNumber?text=${Uri.encodeComponent(message)}';
  }

  static String get supportEmailUrl =>
      'mailto:$supportEmail?subject=${Uri.encodeComponent('$appNameEn support')}';

  /// Free tier: 1 saved resume. Pro: unlimited.
  static const int freeResumeLimit = 1;

  /// AI proxy base URL (Cloudflare Worker, workers/ai-proxy). No AI
  /// key in the app. Empty = AI off, ready-text bank still works.
  /// A build can override with --dart-define=AI_PROXY_URL=https://...
  static const String _aiProxyDefine = String.fromEnvironment('AI_PROXY_URL');
  static const String _aiProxyDefault =
      'https://airesumebuilder-ai-proxy.mohamad-wafaee.workers.dev';
  static String get aiProxyUrl =>
      _aiProxyDefine.isNotEmpty ? _aiProxyDefine : _aiProxyDefault;

  /// AI writing limits (owner decision 2026-12-27): a free user gets
  /// ONE AI use. After that, one rewarded video = +1 AI use. Pro
  /// gets a generous daily cap. The Worker also enforces its own
  /// per-device daily limit server-side to protect the shared
  /// OpenRouter free quota (1,000 requests/day on the account).
  static const int aiFreeUses = 1;
  static const int aiRewardedBonus = 1;
  static const int aiProDailyLimit = 50;
}
