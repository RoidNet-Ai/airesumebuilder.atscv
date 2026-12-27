import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/ads/native_ad_card.dart';
import '../core/billing/billing.dart';
import '../core/config/app_config.dart';
import '../core/l10n/strings.dart';
import '../core/model/resume.dart';
import '../core/state/app_state.dart';
import 'career_pages.dart';
import 'import_pages.dart';
import 'paywall_page.dart';
import 'ui.dart';
import 'wizard_page.dart';

/// Home: one big Start button, the saved resumes with clear Edit/Delete
/// text buttons, and a labelled native ad in the list (Pro removes it).
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  Future<void> _newResume(BuildContext context, WidgetRef ref) async {
    final pro = ref.read(billingProvider).pro;
    final state = ref.read(appStateProvider);
    if (!pro && state.resumes.length >= AppConfig.freeResumeLimit) {
      await showPaywall(context);
      return;
    }
    final resume = Resume(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
    );
    ref.read(appStateProvider.notifier).saveResume(resume, pro: pro);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WizardPage(resume: resume)),
    );
    // Paywall once, after first value (first finished resume flow).
    if (!context.mounted) return;
    final after = ref.read(appStateProvider);
    if (!after.paywallSeen && !ref.read(billingProvider).pro) {
      ref.read(appStateProvider.notifier).setPaywallSeen();
      await showPaywall(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final pro = ref.watch(billingProvider).pro;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GradientHeader(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset('assets/icons/icon.jpg',
                          width: 64, height: 64),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        context.tr('appName'),
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.15,
                        ),
                      ),
                    ),
                    if (pro)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Brand.amber,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text('PRO',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  context.tr('tagline'),
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.35),
                ),
                const SizedBox(height: 18),
                BigButton(
                  key: const Key('start-resume'),
                  label: context.tr('homeCreate'),
                  icon: Icons.add_circle,
                  color: Brand.orange,
                  onPressed: () => _newResume(context, ref),
                ),
                const SizedBox(height: 12),
                BigButton(
                  key: const Key('home-upload'),
                  label: context.tr('homeUpload'),
                  icon: Icons.upload_file,
                  color: Brand.teal,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ImportPage()),
                  ),
                ),
                const SizedBox(height: 12),
                BigButton(
                  key: const Key('home-check'),
                  label: context.tr('homeCheck'),
                  icon: Icons.fact_check,
                  color: Brand.violet,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CheckPage()),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('myResumes'),
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 14),
              if (state.resumes.isEmpty) ...[
                Text(context.tr('emptyTitle'),
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(context.tr('emptyBody'),
                    style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 16),
                Text(context.tr('example'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(context.tr('exampleBody'),
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 14),
                ResumePreview(
                    resume: sampleResume(state.lang), lang: state.lang),
              ] else ...[
                for (var i = 0; i < state.resumes.length; i++) ...[
                  _ResumeCard(resume: state.resumes[i], lang: state.lang),
                  if (i == 0 && !pro) const NativeAdCard(),
                ],
              ],
              const SizedBox(height: 24),
              Text(context.tr('careerTools'),
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 14),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.record_voice_over,
                      color: Brand.teal, size: 36),
                  title: Text(context.tr('interviewTitle'),
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800)),
                  subtitle: Text(context.tr('interviewBody')),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) =>
                            const CareerToolPage(kind: 'interview')),
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  leading:
                      const Icon(Icons.mail, color: Brand.orange, size: 36),
                  title: Text(context.tr('outreachTitle'),
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800)),
                  subtitle: Text(context.tr('outreachBody')),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) =>
                            const CareerToolPage(kind: 'outreach')),
                  ),
                ),
              ),
              Card(
                color: const Color(0xFFE6F2F0),
                child: ListTile(
                  leading: const Icon(Icons.lock,
                      color: Brand.teal, size: 32),
                  title: Text(context.tr('privacyTitle'),
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800)),
                  subtitle: Text(context.tr('privacyBody')),
                ),
              ),
              if (!pro && state.resumes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Card(
                  color: const Color(0xFFF1EAFE),
                  child: ListTile(
                    leading: const Icon(Icons.workspace_premium,
                        color: Brand.violet, size: 36),
                    title: Text(context.tr('freeLimitTitle'),
                        style: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w800)),
                    subtitle: Text(context.tr('freeLimitBody')),
                    trailing: const Icon(Icons.arrow_forward),
                    onTap: () => showPaywall(context),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ResumeCard extends ConsumerWidget {
  const _ResumeCard({required this.resume, required this.lang});

  final Resume resume;
  final String lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = atsReport(resume);
    final scoreColor = report.score >= 80
        ? const Color(0xFF12805C)
        : report.score >= 55
            ? Brand.orange
            : Colors.red;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: resume.template.accent,
                  child: const Icon(Icons.description,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(resume.displayTitle,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800)),
                      if (resume.jobTitle.trim().isNotEmpty)
                        Text(resume.jobTitle,
                            style: const TextStyle(
                                fontSize: 16, color: Color(0xFF5B6B78))),
                    ],
                  ),
                ),
                Column(
                  children: [
                    Text('${report.score}',
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: scoreColor,
                            height: 1)),
                    const Text('ATS',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        textStyle: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            WizardPage(resume: resume, startStep: stepPreview),
                      ),
                    ),
                    icon: const Icon(Icons.visibility),
                    label: Text(context.tr('openResume')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        textStyle: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => WizardPage(resume: resume)),
                    ),
                    icon: const Icon(Icons.edit),
                    label: Text(context.tr('editResume')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        textStyle: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    onPressed: () async {
                      final yes = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: Text(context.tr('deleteConfirm')),
                          content: Text(
                              '${resume.displayTitle}\n${context.tr('deleteBody')}'),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(false),
                              child: Text(context.tr('cancel')),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  minimumSize: const Size(110, 52)),
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(true),
                              child: Text(context.tr('delete')),
                            ),
                          ],
                        ),
                      );
                      if (yes == true) {
                        ref
                            .read(appStateProvider.notifier)
                            .deleteResume(resume.id);
                      }
                    },
                    icon: const Icon(Icons.delete),
                    label: Text(context.tr('deleteResume')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// First-run onboarding: 3 simple pages, then straight to the wizard
/// value. Language choice first, big and clear.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appStateProvider).lang;
    final pages = [
      (Icons.question_answer, 'onb1t', 'onb1b'),
      (Icons.auto_awesome, 'onb2t', 'onb2b'),
      (Icons.verified, 'onb3t', 'onb3b'),
    ];
    final (icon, titleKey, bodyKey) = pages[_page];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('English',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    selected: lang == 'en',
                    selectedColor: const Color(0xFFE6F2F0),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    onSelected: (_) =>
                        ref.read(appStateProvider.notifier).setLang('en'),
                  ),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: const Text('العربية',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    selected: lang == 'ar',
                    selectedColor: const Color(0xFFE6F2F0),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    onSelected: (_) =>
                        ref.read(appStateProvider.notifier).setLang('ar'),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 28),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.asset('assets/icons/icon.jpg',
                            width: 130, height: 130),
                      ),
                      const SizedBox(height: 26),
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: const Color(0xFFF1EAFE),
                        child: Icon(icon, size: 44, color: Brand.violet),
                      ),
                      const SizedBox(height: 18),
                      Text(context.tr(titleKey),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineLarge),
                      const SizedBox(height: 10),
                      Text(context.tr(bodyKey),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < pages.length; i++)
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: i == _page ? 30 : 11,
                              height: 11,
                              decoration: BoxDecoration(
                                color: i == _page
                                    ? Brand.orange
                                    : const Color(0xFFD5DEDB),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              BigButton(
                key: const Key('onboarding-next'),
                label: _page == pages.length - 1
                    ? context.tr('startNow')
                    : context.tr('next'),
                icon: Icons.arrow_forward,
                color: Brand.orange,
                onPressed: () {
                  if (_page < pages.length - 1) {
                    setState(() => _page++);
                  } else {
                    ref.read(appStateProvider.notifier).setOnboarded();
                  }
                },
              ),
              if (_page < pages.length - 1)
                TextButton(
                  onPressed: () =>
                      ref.read(appStateProvider.notifier).setOnboarded(),
                  child: Text(context.tr('skip'),
                      style: const TextStyle(fontSize: 17)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
