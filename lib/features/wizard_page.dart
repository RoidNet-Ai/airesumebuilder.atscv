import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../core/ads/fullscreen_ads.dart';
import '../core/ads/rewarded_ad.dart';
import '../core/ai/ai_service.dart';
import '../core/billing/billing.dart';
import '../core/l10n/strings.dart';
import '../core/model/resume.dart';
import '../core/pdf/resume_pdf.dart';
import '../core/review_prompt.dart';
import '../core/state/app_state.dart';
import 'paywall_page.dart';
import 'ui.dart';

/// The heart of the app: one simple question per page, huge bold text,
/// one big Next button. 14 steps. Every answer saves right away.
class WizardPage extends ConsumerStatefulWidget {
  const WizardPage({super.key, required this.resume, this.startStep = 0});

  final Resume resume;
  final int startStep;

  @override
  ConsumerState<WizardPage> createState() => _WizardPageState();
}

class _WizardPageState extends ConsumerState<WizardPage> {
  late final Resume _r;
  late int _step;
  final _pageController = PageController();

  final _name = TextEditingController();
  final _job = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _linkedin = TextEditingController();
  final _website = TextEditingController();
  final _summary = TextEditingController();
  final _skillInput = TextEditingController();
  final _langInput = TextEditingController();
  final _certInput = TextEditingController();
  final _achInput = TextEditingController();
  final _cover = TextEditingController();
  final _jobAd = TextEditingController();
  KeywordMatch? _match;
  bool _aiBusy = false;

  @override
  void initState() {
    super.initState();
    _r = widget.resume;
    _step = widget.startStep.clamp(0, wizardSteps - 1);
    _name.text = _r.name;
    _job.text = _r.jobTitle;
    _email.text = _r.email;
    _phone.text = _r.phone;
    _city.text = _r.city;
    _linkedin.text = _r.linkedin;
    _website.text = _r.website;
    _summary.text = _r.summary;
    _cover.text = _r.coverLetter;
    if (_r.jobs.isEmpty) _r.jobs.add(JobEntry());
    if (_r.education.isEmpty) _r.education.add(EduEntry());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_step > 0 && _pageController.hasClients) {
        _pageController.jumpToPage(_step);
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final c in [
      _name, _job, _email, _phone, _city, _linkedin, _website, _summary,
      _skillInput, _langInput, _certInput, _achInput, _cover, _jobAd,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _sync() {
    _r.name = _name.text.trim();
    _r.jobTitle = _job.text.trim();
    _r.email = _email.text.trim();
    _r.phone = _phone.text.trim();
    _r.city = _city.text.trim();
    _r.linkedin = _linkedin.text.trim();
    _r.website = _website.text.trim();
    _r.summary = _summary.text.trim();
    _r.coverLetter = _cover.text.trim();
  }

  void _save() {
    _sync();
    final pro = ref.read(billingProvider).pro;
    ref.read(appStateProvider.notifier).saveResume(_r, pro: pro);
  }

  void _go(int step) {
    _save();
    setState(() => _step = step.clamp(0, wizardSteps - 1));
    _pageController.animateToPage(
      _step,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOut,
    );
  }

  void _next() {
    if (_step < wizardSteps - 1) {
      _go(_step + 1);
    } else {
      _save();
      Navigator.of(context).pop();
    }
  }

  void _back() {
    if (_step > 0) {
      _go(_step - 1);
    } else {
      _save();
      Navigator.of(context).pop();
    }
  }

  String _contentLang(String uiLang) =>
      _r.contentLang.isEmpty ? uiLang : _r.contentLang;

  void _snack(String key) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr(key))));
  }

  /// One big simple AI button flow: messy words in, polished text out,
  /// before/after, accept or keep mine. Free = 1 use total, then a
  /// rewarded video = +1 use, Pro = 50/day. On any failure the user's
  /// words stay untouched and the ready-text bank is the fallback.
  Future<void> _improveWithAi({
    required String task,
    required String lang,
    required String text,
    required ValueChanged<String> onAccept,
  }) async {
    if (_aiBusy) return;
    if (text.trim().length < 8) {
      _snack('aiWriteFirst');
      return;
    }
    final pro = ref.read(billingProvider).pro;
    final notifier = ref.read(appStateProvider.notifier);
    if (!notifier.aiAllowed(pro: pro)) {
      if (pro) {
        _snack('aiNoUses');
        return;
      }
      final earned = await ref.read(rewardedAdRunnerProvider)();
      if (!mounted) return;
      if (earned) {
        notifier.grantAiBonus();
        _snack('rewardedDone');
      } else {
        _snack('aiNoUses');
        if (mounted) showPaywall(context);
        return;
      }
    }
    setState(() => _aiBusy = true);
    final service = AiService(ref.read(prefsProvider));
    final result = await service.improve(
      task: task,
      lang: lang,
      text: text,
      jobTitle: _r.jobTitle,
      category: _r.categoryId,
    );
    if (!mounted) return;
    setState(() => _aiBusy = false);
    if (!result.ok) {
      _snack(result.error == 'not_configured' ? 'aiNotReady' : 'aiOffline');
      return;
    }
    notifier.recordAiUse();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('improveAi')),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ctx.tr('aiBefore'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(text, style: const TextStyle(fontSize: 16, height: 1.45)),
              const SizedBox(height: 16),
              Text(ctx.tr('aiAfter'),
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Brand.violet)),
              const SizedBox(height: 6),
              Text(result.text!,
                  style: const TextStyle(fontSize: 17, height: 1.5)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.tr('aiKeepMine')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.tr('aiAccept')),
          ),
        ],
      ),
    );
    if (accepted == true && mounted) {
      setState(() => onAccept(result.text!));
      _save();
    }
  }

  Widget _aiButton({
    required String task,
    required String lang,
    required String Function() text,
    required ValueChanged<String> onAccept,
  }) {
    final pro = ref.watch(billingProvider).pro;
    final state = ref.watch(appStateProvider);
    final left = ref.read(appStateProvider.notifier).aiUsesLeft(pro: pro);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          key: Key('ai-$task'),
          onPressed: _aiBusy
              ? null
              : () => _improveWithAi(
                    task: task,
                    lang: lang,
                    text: text(),
                    onAccept: onAccept,
                  ),
          style: FilledButton.styleFrom(backgroundColor: Brand.violet),
          icon: _aiBusy
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 3),
                )
              : const Icon(Icons.auto_awesome, size: 26),
          label: Text(_aiBusy ? context.tr('aiWorking') : context.tr('improveAi')),
        ),
        const SizedBox(height: 6),
        Text(
          pro
              ? context.tr('aiProCap')
              : left > 0
                  ? context.tr('aiFreeUse')
                  : '${context.tr('aiNoUses')} ${context.tr('aiWatchAd')}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: Color(0xFF5B6B78)),
        ),
        if (state.aiUsesTotal < 0) const SizedBox.shrink(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appStateProvider).lang;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Brand.paper,
        elevation: 0,
        leading: IconButton(
          key: const Key('wizard-back'),
          iconSize: 30,
          onPressed: _back,
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          '${context.tr('step')} ${_step + 1} ${context.tr('of')} $wizardSteps',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (_step + 1) / wizardSteps,
                minHeight: 10,
                backgroundColor: const Color(0xFFDDE8E4),
                color: Brand.orange,
              ),
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _textStep(
                  title: context.tr('qName'),
                  hint: context.tr('qNameHint'),
                  controller: _name,
                  icon: Icons.person,
                  autofocus: _r.name.isEmpty,
                ),
                _textStep(
                  title: context.tr('qJob'),
                  hint: context.tr('qJobHint'),
                  controller: _job,
                  icon: Icons.work,
                ),
                _categoryStep(lang),
                _contactStep(),
                _photoStep(),
                _summaryStep(_contentLang(lang)),
                _experienceStep(_contentLang(lang)),
                _educationStep(),
                _skillsStep(_contentLang(lang)),
                _languagesStep(),
                _extrasStep(),
                _coverStep(_contentLang(lang)),
                _templateStep(_contentLang(lang)),
                _atsStep(lang),
                _previewStep(_contentLang(lang)),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 14),
              child: Row(
                children: [
                  if (_step > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _back,
                        child: Text(context.tr('back')),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: BigButton(
                      key: const Key('wizard-next'),
                      label: _step == wizardSteps - 1
                          ? context.tr('finish')
                          : context.tr('next'),
                      icon: _step == wizardSteps - 1
                          ? Icons.check_circle
                          : Icons.arrow_forward,
                      color: Brand.orange,
                      onPressed: _next,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _page({required String title, String? body, required Widget child}) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineLarge),
        if (body != null) ...[
          const SizedBox(height: 8),
          Text(body, style: Theme.of(context).textTheme.bodyLarge),
        ],
        const SizedBox(height: 22),
        child,
      ],
    );
  }

  Widget _textStep({
    required String title,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    bool autofocus = false,
  }) {
    return _page(
      title: title,
      child: Column(
        children: [
          CircleAvatar(
            radius: 44,
            backgroundColor: const Color(0xFFE6F2F0),
            child: Icon(icon, size: 48, color: Brand.teal),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: controller,
            autofocus: autofocus,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            decoration: InputDecoration(hintText: hint),
            onChanged: (_) => _sync(),
          ),
        ],
      ),
    );
  }

  Widget _categoryStep(String lang) {
    return _page(
      title: context.tr('qCategory'),
      body: context.tr('qCategoryBody'),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final c in jobCategories)
            ChoiceChip(
              label: Text(c.label(lang),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              selected: _r.categoryId == c.id,
              selectedColor: const Color(0xFFE6F2F0),
              side: BorderSide(
                color: _r.categoryId == c.id
                    ? Brand.tealLight
                    : const Color(0xFFD5DEDB),
                width: _r.categoryId == c.id ? 2.4 : 1.4,
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onSelected: (_) => setState(() => _r.categoryId = c.id),
            ),
        ],
      ),
    );
  }

  Widget _contactStep() {
    Widget field(String label, TextEditingController c, IconData icon,
        TextInputType type) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: c,
              keyboardType: type,
              style:
                  const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
              decoration: InputDecoration(prefixIcon: Icon(icon)),
              onChanged: (_) => _sync(),
            ),
          ],
        ),
      );
    }

    return _page(
      title: context.tr('qContact'),
      child: Column(
        children: [
          field(context.tr('email'), _email, Icons.email,
              TextInputType.emailAddress),
          field(context.tr('phone'), _phone, Icons.phone, TextInputType.phone),
          field(context.tr('city'), _city, Icons.location_city,
              TextInputType.text),
          field(context.tr('linkedin'), _linkedin, Icons.link,
              TextInputType.url),
          field(context.tr('websiteLink'), _website, Icons.language,
              TextInputType.url),
        ],
      ),
    );
  }

  Widget _summaryStep(String lang) {
    final cat = categoryById(_r.categoryId);
    return _page(
      title: context.tr('qSummary'),
      body: context.tr('qSummaryBody'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('summaryGuide'),
              style: const TextStyle(fontSize: 16, color: Color(0xFF5B6B78))),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Brand.violet, size: 26),
              const SizedBox(width: 8),
              Text(context.tr('smartIdeas'),
                  style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
          const SizedBox(height: 12),
          for (final s in cat.summaries(lang))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => setState(() {
                  _summary.text = s;
                  _sync();
                }),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _summary.text == s
                        ? const Color(0xFFF1EAFE)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _summary.text == s
                          ? Brand.violet
                          : const Color(0xFFD5DEDB),
                      width: _summary.text == s ? 2.4 : 1.4,
                    ),
                  ),
                  child: Text(s,
                      style: const TextStyle(fontSize: 18, height: 1.45)),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(context.tr('writeOwn'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _summary,
            maxLines: 4,
            style: const TextStyle(fontSize: 19, height: 1.45),
            decoration: InputDecoration(hintText: context.tr('summaryHint')),
            onChanged: (_) => _sync(),
          ),
          const SizedBox(height: 14),
          _aiButton(
            task: 'summary',
            lang: lang,
            text: () => _summary.text,
            onAccept: (v) {
              _summary.text = v;
              _sync();
            },
          ),
        ],
      ),
    );
  }

  Widget _smallField(String label, String initial,
      ValueChanged<String> onChanged,
      {TextInputType? type, int maxLines = 1, Key? key}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          TextFormField(
            key: key ?? ValueKey('$label-$initial'),
            initialValue: initial,
            keyboardType: type,
            maxLines: maxLines,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _experienceStep(String lang) {
    final cat = categoryById(_r.categoryId);
    return _page(
      title: context.tr('qExperience'),
      body: context.tr('qExperienceBody'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('bulletsGuide'),
              style: const TextStyle(fontSize: 16, color: Color(0xFF5B6B78))),
          const SizedBox(height: 14),
          for (var i = 0; i < _r.jobs.length; i++) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _smallField(context.tr('jobTitle'), _r.jobs[i].title,
                        (v) => _r.jobs[i].title = v,
                        key: ValueKey('job-title-$i')),
                    _smallField(context.tr('company'), _r.jobs[i].company,
                        (v) => _r.jobs[i].company = v,
                        key: ValueKey('job-company-$i')),
                    Row(
                      children: [
                        Expanded(
                          child: _smallField(
                              context.tr('fromYear'), _r.jobs[i].fromYear,
                              (v) => _r.jobs[i].fromYear = v,
                              type: TextInputType.number,
                              key: ValueKey('job-from-$i')),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _smallField(
                              context.tr('toYear'), _r.jobs[i].toYear,
                              (v) => _r.jobs[i].toYear = v,
                              key: ValueKey('job-to-$i')),
                        ),
                      ],
                    ),
                    _smallField(
                      context.tr('whatDidYouDo'),
                      _r.jobs[i].effectiveBullets.join('\n'),
                      (v) => _r.jobs[i].setBullets(v.split('\n')),
                      maxLines: 5,
                      key: ValueKey(
                          'job-bullets-$i-${_r.jobs[i].effectiveBullets.length}-${_r.jobs[i].details.hashCode}'),
                    ),
                    _aiButton(
                      task: 'bullets',
                      lang: lang,
                      text: () => _r.jobs[i].effectiveBullets.join('\n'),
                      onAccept: (v) => _r.jobs[i].setBullets(
                        v
                            .split('\n')
                            .map((e) =>
                                e.replaceAll(RegExp(r'^[-•*\s]+'), '').trim())
                            .where((e) => e.isNotEmpty)
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(context.tr('smartIdeas'),
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final b in cat.bullets(lang))
                          FilterChip(
                            label: Text(b,
                                style: const TextStyle(fontSize: 14)),
                            selected:
                                _r.jobs[i].effectiveBullets.contains(b),
                            selectedColor: const Color(0xFFE6F2F0),
                            onSelected: (on) => setState(() {
                              final cur = [..._r.jobs[i].effectiveBullets];
                              if (on) {
                                if (cur.length < 6) cur.add(b);
                              } else {
                                cur.remove(b);
                              }
                              _r.jobs[i].setBullets(cur);
                            }),
                          ),
                      ],
                    ),
                    if (_r.jobs.length > 1)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: () =>
                              setState(() => _r.jobs.removeAt(i)),
                          icon: const Icon(Icons.delete, color: Colors.red),
                          label: Text(context.tr('delete'),
                              style: const TextStyle(
                                  color: Colors.red,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          OutlinedButton.icon(
            onPressed: () => setState(() => _r.jobs.add(JobEntry())),
            icon: const Icon(Icons.add_circle, size: 26),
            label: Text(context.tr('addAnotherJob')),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _next,
            child: Text(context.tr('noExperience'),
                style: const TextStyle(fontSize: 17)),
          ),
        ],
      ),
    );
  }

  Widget _educationStep() {
    return _page(
      title: context.tr('qEducation'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < _r.education.length; i++) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _smallField(context.tr('degree'), _r.education[i].degree,
                        (v) => _r.education[i].degree = v,
                        key: ValueKey('edu-degree-$i')),
                    _smallField(context.tr('school'), _r.education[i].school,
                        (v) => _r.education[i].school = v,
                        key: ValueKey('edu-school-$i')),
                    _smallField(context.tr('gradYear'), _r.education[i].year,
                        (v) => _r.education[i].year = v,
                        type: TextInputType.number,
                        key: ValueKey('edu-year-$i')),
                    if (_r.education.length > 1)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: () =>
                              setState(() => _r.education.removeAt(i)),
                          icon: const Icon(Icons.delete, color: Colors.red),
                          label: Text(context.tr('delete'),
                              style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          OutlinedButton.icon(
            onPressed: () => setState(() => _r.education.add(EduEntry())),
            icon: const Icon(Icons.add_circle, size: 26),
            label: Text(context.tr('addAnotherEducation')),
          ),
        ],
      ),
    );
  }

  Widget _skillsStep(String lang) {
    final cat = categoryById(_r.categoryId);
    final suggestions = cat.skills(lang);
    final all = {...suggestions, ..._r.skills}.toList();
    return _page(
      title: context.tr('qSkills'),
      body: context.tr('qSkillsBody'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${_r.skills.length} / 12',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _r.skills.length >= 8 && _r.skills.length <= 12
                    ? const Color(0xFF12805C)
                    : Brand.orange,
              )),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final s in all)
                FilterChip(
                  label: Text(s,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  selected: _r.skills.contains(s),
                  selectedColor: const Color(0xFFE6F2F0),
                  checkmarkColor: Brand.teal,
                  side: BorderSide(
                    color: _r.skills.contains(s)
                        ? Brand.tealLight
                        : const Color(0xFFD5DEDB),
                    width: _r.skills.contains(s) ? 2.2 : 1.4,
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  onSelected: (on) => setState(() {
                    if (on) {
                      _r.skills.add(s);
                    } else {
                      _r.skills.remove(s);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _skillInput,
                  style: const TextStyle(fontSize: 19),
                  decoration: InputDecoration(hintText: context.tr('addSkill')),
                  onSubmitted: (_) => _addSkill(),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _addSkill,
                style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 62)),
                child: const Icon(Icons.add, size: 30),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _addSkill() {
    final v = _skillInput.text.trim();
    if (v.isEmpty) return;
    setState(() {
      if (!_r.skills.contains(v)) _r.skills.add(v);
      _skillInput.clear();
    });
  }

  Widget _languagesStep() {
    const levels = ['levelBasic', 'levelGood', 'levelFluent', 'levelNative'];
    return _page(
      title: context.tr('qLanguages'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < _r.languages.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(_r.languages[i].name,
                              style: const TextStyle(
                                  fontSize: 21, fontWeight: FontWeight.w800)),
                        ),
                        TextButton.icon(
                          onPressed: () =>
                              setState(() => _r.languages.removeAt(i)),
                          icon: const Icon(Icons.delete, color: Colors.red),
                          label: Text(context.tr('delete'),
                              style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (var lv = 0; lv < levels.length; lv++)
                          ChoiceChip(
                            label: Text(context.tr(levels[lv])),
                            selected: _r.languages[i].level == lv,
                            selectedColor: const Color(0xFFE6F2F0),
                            onSelected: (_) =>
                                setState(() => _r.languages[i].level = lv),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _langInput,
                  style: const TextStyle(fontSize: 19),
                  decoration:
                      InputDecoration(hintText: context.tr('addLanguage')),
                  onSubmitted: (_) => _addLanguage(),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _addLanguage,
                style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 62)),
                child: const Icon(Icons.add, size: 30),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _addLanguage() {
    final v = _langInput.text.trim();
    if (v.isEmpty) return;
    setState(() {
      _r.languages.add(LangEntry(name: v, level: 1));
      _langInput.clear();
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 90,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return;
      // Simple square crop (center) + resize, stored on-device only.
      final side = decoded.width < decoded.height
          ? decoded.width
          : decoded.height;
      final cropped = img.copyCrop(
        decoded,
        x: (decoded.width - side) ~/ 2,
        y: (decoded.height - side) ~/ 2,
        width: side,
        height: side,
      );
      final small = img.copyResize(cropped, width: 512, height: 512);
      setState(() {
        _r.photoBase64 = base64Encode(img.encodeJpg(small, quality: 85));
        _r.showPhoto = true;
      });
      _save();
    } catch (_) {
      if (mounted) _snack('aiOffline');
    }
  }

  Widget _photoStep() {
    final hasPhoto = _r.photoBase64.isNotEmpty;
    return _page(
      title: context.tr('qPhoto'),
      body: context.tr('qPhotoBody'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: hasPhoto
                ? ClipOval(
                    child: Image.memory(
                      base64Decode(_r.photoBase64),
                      width: 180,
                      height: 180,
                      fit: BoxFit.cover,
                    ),
                  )
                : CircleAvatar(
                    radius: 90,
                    backgroundColor: const Color(0xFFE6F2F0),
                    child: Icon(Icons.person,
                        size: 96, color: Brand.teal.withValues(alpha: 0.5)),
                  ),
          ),
          const SizedBox(height: 22),
          BigButton(
            key: const Key('pick-photo'),
            label: context.tr('pickGallery'),
            icon: Icons.photo_library,
            color: Brand.teal,
            onPressed: () => _pickPhoto(ImageSource.gallery),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _pickPhoto(ImageSource.camera),
            icon: const Icon(Icons.camera_alt, size: 26),
            label: Text(context.tr('takePhoto')),
          ),
          if (hasPhoto) ...[
            const SizedBox(height: 12),
            SwitchListTile(
              title: Text(context.tr('showPhoto'),
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w700)),
              value: _r.showPhoto,
              onChanged: (v) => setState(() => _r.showPhoto = v),
            ),
            TextButton.icon(
              onPressed: () => setState(() => _r.photoBase64 = ''),
              icon: const Icon(Icons.delete, color: Colors.red),
              label: Text(context.tr('removePhoto'),
                  style: const TextStyle(
                      color: Colors.red,
                      fontSize: 17,
                      fontWeight: FontWeight.w800)),
            ),
          ],
          const SizedBox(height: 8),
          Text(context.tr('photoNote'),
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 15, color: Color(0xFF5B6B78))),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('skip-photo'),
            onPressed: _next,
            child: Text(context.tr('skipPhoto'),
                style: const TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }

  Widget _extrasStep() {
    Widget addRow(TextEditingController c, String hint, VoidCallback onAdd) {
      return Row(
        children: [
          Expanded(
            child: TextField(
              controller: c,
              style: const TextStyle(fontSize: 18),
              decoration: InputDecoration(hintText: hint),
              onSubmitted: (_) => onAdd(),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: onAdd,
            style: FilledButton.styleFrom(minimumSize: const Size(64, 62)),
            child: const Icon(Icons.add, size: 30),
          ),
        ],
      );
    }

    return _page(
      title: context.tr('qExtras'),
      body: context.tr('qExtrasBody'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('projects'),
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          for (var i = 0; i < _r.projects.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _smallField(context.tr('projectTitle'),
                        _r.projects[i].title, (v) => _r.projects[i].title = v,
                        key: ValueKey('proj-title-$i')),
                    _smallField(context.tr('projectDetails'),
                        _r.projects[i].details,
                        (v) => _r.projects[i].details = v,
                        maxLines: 3, key: ValueKey('proj-details-$i')),
                    _smallField(context.tr('projectLink'), _r.projects[i].link,
                        (v) => _r.projects[i].link = v,
                        key: ValueKey('proj-link-$i')),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: () =>
                            setState(() => _r.projects.removeAt(i)),
                        icon: const Icon(Icons.delete, color: Colors.red),
                        label: Text(context.tr('delete'),
                            style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => setState(() => _r.projects.add(ProjectEntry())),
            icon: const Icon(Icons.add_circle, size: 26),
            label: Text(context.tr('addProject')),
          ),
          const SizedBox(height: 24),
          Text(context.tr('certifications'),
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          for (var i = 0; i < _r.certifications.length; i++)
            ListTile(
              title: Text(_r.certifications[i],
                  style: const TextStyle(fontSize: 18)),
              trailing: TextButton(
                onPressed: () =>
                    setState(() => _r.certifications.removeAt(i)),
                child: Text(context.tr('delete')),
              ),
            ),
          addRow(_certInput, context.tr('certHint'), () {
            final v = _certInput.text.trim();
            if (v.isEmpty) return;
            setState(() {
              _r.certifications.add(v);
              _certInput.clear();
            });
          }),
          const SizedBox(height: 24),
          Text(context.tr('achievements'),
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          for (var i = 0; i < _r.achievements.length; i++)
            ListTile(
              title: Text(_r.achievements[i],
                  style: const TextStyle(fontSize: 18)),
              trailing: TextButton(
                onPressed: () =>
                    setState(() => _r.achievements.removeAt(i)),
                child: Text(context.tr('delete')),
              ),
            ),
          addRow(_achInput, context.tr('achHint'), () {
            final v = _achInput.text.trim();
            if (v.isEmpty) return;
            setState(() {
              _r.achievements.add(v);
              _achInput.clear();
            });
          }),
        ],
      ),
    );
  }

  Widget _coverStep(String lang) {
    return _page(
      title: context.tr('qCover'),
      body: context.tr('qCoverBody'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final key in ['coverReady1', 'coverReady2'])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => setState(() {
                  _cover.text = Strings.of(lang, key);
                  _sync();
                }),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFD5DEDB)),
                  ),
                  child: Text(Strings.of(lang, key),
                      style: const TextStyle(fontSize: 17, height: 1.45)),
                ),
              ),
            ),
          TextField(
            controller: _cover,
            maxLines: 8,
            style: const TextStyle(fontSize: 19, height: 1.5),
            decoration: InputDecoration(hintText: context.tr('coverHint')),
            onChanged: (_) => _sync(),
          ),
          const SizedBox(height: 14),
          _aiButton(
            task: 'cover',
            lang: lang,
            text: () => _cover.text,
            onAccept: (v) {
              _cover.text = v;
              _sync();
            },
          ),
          if (_cover.text.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () async {
                _save();
                final bytes = await buildCoverLetterPdf(_r, lang: lang);
                final dir = await getTemporaryDirectory();
                final file = File('${dir.path}/cover_letter.pdf');
                await file.writeAsBytes(bytes, flush: true);
                await SharePlus.instance.share(
                  ShareParams(files: [XFile(file.path)]),
                );
              },
              icon: const Icon(Icons.picture_as_pdf, size: 26),
              label: Text(context.tr('shareCover')),
            ),
          ],
        ],
      ),
    );
  }

  Widget _templateStep(String lang) {
    _sync();
    final pro = ref.watch(billingProvider).pro;
    final notifier = ref.read(appStateProvider.notifier);
    ref.watch(appStateProvider);
    Widget group(String title, String body, List<ResumeTemplateDef> items) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          Text(body,
              style: const TextStyle(fontSize: 15, color: Color(0xFF5B6B78))),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.62,
            ),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final tpl = items[i];
              final unlocked =
                  notifier.templateUnlocked(_r.id, tpl, pro: pro);
              final selected = _r.templateId == tpl.id;
              return InkWell(
                key: Key('template-${tpl.id}'),
                borderRadius: BorderRadius.circular(16),
                onTap: () async {
                  if (unlocked) {
                    setState(() => _r.templateId = tpl.id);
                    _save();
                    return;
                  }
                  final earned =
                      await ref.read(rewardedAdRunnerProvider)();
                  if (!mounted) return;
                  if (earned) {
                    notifier.unlockTemplate(_r.id, tpl);
                    setState(() => _r.templateId = tpl.id);
                    _save();
                    _snack('rewardedDone');
                  } else {
                    _snack('rewardedFail');
                    if (context.mounted) showPaywall(context);
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? Brand.tealLight
                          : const Color(0xFFD5DEDB),
                      width: selected ? 3 : 1.4,
                    ),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ResumePreview(
                          resume: _r,
                          lang: lang,
                          compact: true,
                          templateOverride: tpl,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tpl.name(lang),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (selected)
                            const Icon(Icons.check_circle,
                                color: Brand.tealLight, size: 24)
                          else if (!unlocked)
                            const Icon(Icons.lock,
                                color: Brand.orange, size: 22),
                        ],
                      ),
                      Text(
                        tpl.free
                            ? context.tr('free')
                            : unlocked
                                ? context.tr('pro')
                                : '${context.tr('pro')} • ${context.tr('watchAdUnlock')}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: tpl.free ? Brand.tealLight : Brand.orange,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      );
    }

    return _page(
      title: context.tr('qTemplate'),
      body: context.tr('qTemplateBody'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Resume language, separate from UI language.
          Wrap(
            spacing: 10,
            children: [
              for (final (code, label) in [
                ('en', 'English CV'),
                ('ar', 'سيرة بالعربية'),
              ])
                ChoiceChip(
                  label: Text(label,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  selected: _contentLang(lang) == code,
                  selectedColor: const Color(0xFFE6F2F0),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  onSelected: (_) => setState(() => _r.contentLang = code),
                ),
            ],
          ),
          const SizedBox(height: 20),
          group(
            context.tr('atsSafe'),
            context.tr('atsSafeBody'),
            resumeTemplates.where((t) => t.atsSafe).toList(),
          ),
          group(
            context.tr('designLook'),
            context.tr('designBody'),
            resumeTemplates.where((t) => !t.atsSafe).toList(),
          ),
        ],
      ),
    );
  }

  Widget _atsStep(String lang) {
    _sync();
    final report = atsReport(_r);
    final pro = ref.watch(billingProvider).pro;
    final color = report.score >= 80
        ? const Color(0xFF12805C)
        : report.score >= 55
            ? Brand.orange
            : Colors.red;
    return _page(
      title: context.tr('qAts'),
      body: context.tr('atsBody'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 170,
                  height: 170,
                  child: CircularProgressIndicator(
                    value: report.score / 100,
                    strokeWidth: 16,
                    backgroundColor: const Color(0xFFDDE8E4),
                    color: color,
                  ),
                ),
                Column(
                  children: [
                    Text('${report.score}',
                        style: TextStyle(
                            fontSize: 54,
                            fontWeight: FontWeight.w800,
                            color: color,
                            height: 1)),
                    Text(context.tr('atsScore'),
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text('${report.words} ${context.tr('wordsCount')}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Color(0xFF5B6B78))),
          const SizedBox(height: 14),
          if (report.failed.isEmpty)
            Text(context.tr('atsGood'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF12805C))),
          const SizedBox(height: 10),
          for (final item in report.items)
            Card(
              child: ListTile(
                leading: Icon(
                  item.pass ? Icons.check_circle : Icons.error,
                  color: item.pass ? const Color(0xFF12805C) : Colors.red,
                  size: 32,
                ),
                title: Text(
                  context.tr(item.pass ? item.key : item.fixKey),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700),
                ),
                trailing: item.pass
                    ? null
                    : FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(84, 48),
                            backgroundColor: Brand.orange),
                        onPressed: () => _go(item.step),
                        child: Text(context.tr('atsFix')),
                      ),
              ),
            ),
          const SizedBox(height: 20),
          Text(context.tr('jobAdTitle'),
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(context.tr('jobAdBody'),
              style: const TextStyle(fontSize: 16, color: Color(0xFF5B6B78))),
          const SizedBox(height: 10),
          TextField(
            controller: _jobAd,
            maxLines: 5,
            style: const TextStyle(fontSize: 17, height: 1.45),
            decoration: InputDecoration(hintText: context.tr('jobAdHint')),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => setState(
                () => _match = keywordMatch(_r, _jobAd.text)),
            icon: const Icon(Icons.search, size: 26),
            label: Text(context.tr('jobAdCheck')),
          ),
          if (_match != null) ...[
            const SizedBox(height: 14),
            Text('${_match!.percent}%',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 40, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 8),
            Text(context.tr('jobAdMatched'),
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF12805C))),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in _match!.matched)
                  Chip(
                    label: Text(k),
                    backgroundColor: const Color(0xFFE6F4EA),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(context.tr('jobAdMissing'),
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.red)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in _match!.missing)
                  Chip(
                    label: Text(k),
                    backgroundColor: const Color(0xFFFDECEA),
                  ),
              ],
            ),
          ],
          if (!pro) ...[
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFFF1EAFE),
              child: ListTile(
                leading: const Icon(Icons.workspace_premium,
                    color: Brand.violet, size: 34),
                title: Text(context.tr('deepAts'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                subtitle: Text(context.tr('deepAtsBody')),
                trailing: const Icon(Icons.arrow_forward),
                onTap: () => showPaywall(context),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<File> _exportPdfFile(String lang) async {
    _save();
    final bytes = await buildResumePdf(_r, lang: lang);
    final dir = await getTemporaryDirectory();
    final safeName =
        _r.displayTitle.replaceAll(RegExp(r'[^A-Za-z0-9 ]'), '').trim();
    final file = File(
        '${dir.path}/${safeName.isEmpty ? 'resume' : safeName.replaceAll(' ', '_')}_CV.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Widget _previewStep(String lang) {
    _sync();
    return _page(
      title: context.tr('preview'),
      body: context.tr('resumeReady'),
      child: Column(
        children: [
          ResumePreview(resume: _r, lang: lang),
          const SizedBox(height: 20),
          BigButton(
            key: const Key('share-pdf'),
            label: context.tr('sharePdf'),
            icon: Icons.picture_as_pdf,
            color: Brand.teal,
            onPressed: () async {
              final file = await _exportPdfFile(lang);
              await SharePlus.instance.share(
                ShareParams(files: [XFile(file.path)], text: _r.displayTitle),
              );
              if (!mounted) return;
              _snack('exported');
              FullscreenAds.maybeShowInterstitial();
              ReviewPrompt.maybeAskAfterValueMoment(
                ref.read(prefsProvider),
                finishedSessions: 1,
              );
            },
          ),
        ],
      ),
    );
  }
}
