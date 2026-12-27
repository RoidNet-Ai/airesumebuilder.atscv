import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/billing/billing.dart';
import '../core/config/app_config.dart';
import '../core/l10n/strings.dart';
import 'ui.dart';

/// Paywall. Closing the first paywall immediately shows the discount
/// offer; closing that goes back (owner rule 2026-12-15). Prices come
/// from the store through RevenueCat; until the RevenueCat project and
/// products exist, the page says purchases are not switched on yet and
/// shows the planned prices clearly as not buyable.
class PaywallPage extends ConsumerStatefulWidget {
  const PaywallPage({super.key, this.discount = false});

  final bool discount;

  @override
  ConsumerState<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends ConsumerState<PaywallPage> {
  String _selected = BillingConfig.yearly;

  @override
  void initState() {
    super.initState();
    if (widget.discount) _selected = BillingConfig.yearlyDiscount;
  }

  void _close() {
    if (!widget.discount) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
            builder: (_) => const PaywallPage(discount: true)),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final billing = ref.watch(billingProvider);
    final plans = widget.discount
        ? const [
            (BillingConfig.yearlyDiscount, 'yearly', r'$24.99'),
            (BillingConfig.lifetimeDiscount, 'lifetime', r'$34.99'),
          ]
        : const [
            (BillingConfig.yearly, 'yearly', r'$34.99'),
            (BillingConfig.monthly, 'monthly', r'$7.99'),
            (BillingConfig.weekly, 'weekly', r'$3.99'),
            (BillingConfig.lifetime, 'lifetime', r'$49.99'),
          ];
    final fullPrices = {
      BillingConfig.yearlyDiscount: r'$34.99',
      BillingConfig.lifetimeDiscount: r'$49.99',
    };

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                key: const Key('paywall-close'),
                iconSize: 32,
                onPressed: _close,
                icon: const Icon(Icons.close),
                tooltip: context.tr('close'),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                children: [
                  const Center(
                    child: CircleAvatar(
                      radius: 42,
                      backgroundColor: Brand.amber,
                      child:
                          Icon(Icons.workspace_premium, size: 48, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr(widget.discount ? 'discountTitle' : 'paywallTitle'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(widget.discount ? 'discountBody' : 'paywallBody'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('paywallFree'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 20),
                  for (final (id, labelKey, plannedPrice) in plans)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _PlanCard(
                        label: context.tr(labelKey),
                        price: billing.packageFor(id)?.storeProduct.priceString ??
                            plannedPrice,
                        fullPrice: fullPrices[id],
                        best: id == BillingConfig.yearly ||
                            id == BillingConfig.yearlyDiscount,
                        bestLabel: context.tr('bestValue'),
                        selected: _selected == id,
                        onTap: () => setState(() => _selected = id),
                      ),
                    ),
                  if (!billing.configured) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        context.tr('payUnavailable'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  BigButton(
                    label: context.tr('seePro'),
                    icon: Icons.lock_open,
                    color: Brand.orange,
                    onPressed: billing.loading
                        ? null
                        : () async {
                            final pkg = billing.packageFor(_selected);
                            if (pkg == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content:
                                        Text(context.tr('payUnavailable'))),
                              );
                              return;
                            }
                            final ok = await ref
                                .read(billingProvider.notifier)
                                .buy(pkg);
                            if (ok && context.mounted) {
                              Navigator.of(context).pop(true);
                            }
                          },
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () async {
                      final ok =
                          await ref.read(billingProvider.notifier).restore();
                      if (ok && context.mounted) Navigator.of(context).pop(true);
                    },
                    child: Text(context.tr('restore'),
                        style: const TextStyle(fontSize: 17)),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => launchUrl(
                            Uri.parse(AppConfig.termsOfUseUrl),
                            mode: LaunchMode.externalApplication),
                        child: Text(context.tr('terms')),
                      ),
                      const Text('•'),
                      TextButton(
                        onPressed: () => launchUrl(
                            Uri.parse(AppConfig.privacyPolicyUrl),
                            mode: LaunchMode.externalApplication),
                        child: Text(context.tr('privacy')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.label,
    required this.price,
    required this.fullPrice,
    required this.best,
    required this.bestLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String price;
  final String? fullPrice;
  final bool best;
  final String bestLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE6F2F0) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Brand.tealLight : const Color(0xFFD5DEDB),
            width: selected ? 2.6 : 1.6,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 30,
              color: Brand.teal,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  if (best)
                    Text(bestLabel,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Brand.orange)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(price,
                    style: const TextStyle(
                        fontSize: 21, fontWeight: FontWeight.w800)),
                if (fullPrice != null)
                  Text(fullPrice!,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF5B6B78),
                        decoration: TextDecoration.lineThrough,
                      )),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the paywall (first page; close shows discount, close again back).
Future<void> showPaywall(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const PaywallPage()),
  );
}
