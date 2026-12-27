import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/billing/billing.dart';
import '../core/config/app_config.dart';
import '../core/l10n/strings.dart';
import '../core/state/app_state.dart';
import 'paywall_page.dart';
import 'ui.dart';

/// Settings: language, Pro, contact by market, legal, about.
/// Arabic UI: WhatsApp button first. English UI: support email first,
/// WhatsApp secondary. The number is never shown as text.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final pro = ref.watch(billingProvider).pro;
    final isAr = state.lang == 'ar';

    Widget tile(IconData icon, String title, VoidCallback onTap,
        {String? subtitle}) {
      return Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          leading: Icon(icon, size: 30, color: Brand.teal),
          title: Text(title,
              style:
                  const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          subtitle: subtitle == null ? null : Text(subtitle),
          trailing: const Icon(Icons.arrow_forward_ios, size: 18),
          onTap: onTap,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      children: [
        Text(context.tr('settings'),
            style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 20),
        Text(context.tr('language'),
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                label: const Center(
                  child: Text('English',
                      style: TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800)),
                ),
                selected: state.lang == 'en',
                selectedColor: const Color(0xFFE6F2F0),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onSelected: (_) =>
                    ref.read(appStateProvider.notifier).setLang('en'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ChoiceChip(
                label: const Center(
                  child: Text('العربية',
                      style: TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800)),
                ),
                selected: state.lang == 'ar',
                selectedColor: const Color(0xFFE6F2F0),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onSelected: (_) =>
                    ref.read(appStateProvider.notifier).setLang('ar'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Card(
          color: pro ? const Color(0xFFE6F2F0) : const Color(0xFFF1EAFE),
          child: ListTile(
            leading: const Icon(Icons.workspace_premium,
                color: Brand.violet, size: 38),
            title: Text(
              pro ? context.tr('proActive') : context.tr('paywallTitle'),
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            subtitle: Text(pro
                ? context.tr('pro')
                : context.tr('paywallBody')),
            trailing: pro ? null : const Icon(Icons.arrow_forward),
            onTap: pro ? null : () => showPaywall(context),
          ),
        ),
        const SizedBox(height: 14),
        if (isAr) ...[
          tile(Icons.chat, context.tr('whatsapp'),
              () => _open(AppConfig.getWhatsappUrl(state.lang))),
          tile(Icons.email, context.tr('supportEmail'),
              () => _open(AppConfig.supportEmailUrl)),
        ] else ...[
          tile(Icons.email, context.tr('supportEmail'),
              () => _open(AppConfig.supportEmailUrl)),
          tile(Icons.chat, context.tr('whatsapp'),
              () => _open(AppConfig.getWhatsappUrl(state.lang))),
        ],
        tile(Icons.star, context.tr('rateApp'), () => _open(AppConfig.playStoreUrl)),
        tile(Icons.apps, context.tr('ourApps'),
            () => _open(AppConfig.ourAppsUrl)),
        tile(Icons.privacy_tip, context.tr('privacy'),
            () => _open(AppConfig.privacyPolicyUrl)),
        tile(Icons.description, context.tr('terms'),
            () => _open(AppConfig.termsOfUseUrl)),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset('assets/icons/icon.jpg', width: 44, height: 44),
            ),
            title: Text(
              isAr ? AppConfig.appNameAr : AppConfig.appNameEn,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
                '${context.tr('version')} 1.0.0 • ${AppConfig.developerName}'),
            trailing: const Icon(Icons.language),
            onTap: () => _open(AppConfig.website),
          ),
        ),
      ],
    );
  }
}
