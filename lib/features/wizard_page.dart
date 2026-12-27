import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/ads/fullscreen_ads.dart';
import '../core/ads/rewarded_ad.dart';
import '../core/billing/billing.dart';
import '../core/l10n/strings.dart';
import '../core/model/resume.dart';
import '../core/pdf/resume_pdf.dart';
import '../core/review_prompt.dart';
import '../core/state/app_state.dart';
import 'paywall_page.dart';
import 'ui.dart';

/// The heart of the app: one simple question per page, huge bold text,
/// one big Next button. Every answer saves right away.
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
  final _summary = TextEditingController();
  final _skillInput = TextEditingController();
  final _langInput = TextEditingController();

  @override
  void initState() {
    super.initState();
    _r = widget.resume;
    _step = widget.startStep;
    _name.text = _r.name;
    _job.text = _r.jobTitle;
    _email.text = _r.email;
    _phone.text = _r.phone;
    _city.text = _r.city;
    _summary.text = _r.summary;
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
      _name, _job, _email, _phone, _city, _summary, _skillInput, _langInput,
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
    _r.summary = _summary.text.trim();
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
                _summaryStep(lang),
                _experienceStep(lang),
                _educationStep(),
                _skillsStep(lang),
                _languagesStep(),
                _templateStep(lang),
                _atsStep(lang),
                _previewStep(lang),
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
        ],
      ),
    );
  }

  Widget _smallField(String label, String initial, ValueChanged<String> onChanged,
      {TextInputType? type, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          TextFormField(
            key: ValueKey('$label-$initial'),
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
          for (var i = 0; i < _r.jobs.length; i++) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _smallField(context.tr('jobTitle'), _r.jobs[i].title,
                        (v) => _r.jobs[i].title = v),
                    _smallField(context.tr('company'), _r.jobs[i].company,
                        (v) => _r.jobs[i].company = v),
                    Row(
                      children: [
                        Expanded(
                          child: _smallField(context.tr('fromYear'),
                              _r.jobs[i].fromYear, (v) => _r.jobs[i].fromYear = v,
                              type: TextInputType.number),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _smallField(context.tr('toYear'),
                              _r.jobs[i].toYear, (v) => _r.jobs[i].toYear = v),
                        ),
                      ],
                    ),
                    _smallField(context.tr('whatDidYouDo'), _r.jobs[i].details,
                        (v) => _r.jobs[i].details = v, maxLines: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final b in cat.bullets(lang))
                          ActionChip(
                            avatar: const Icon(Icons.add, size: 18),
                            label: Text(b,
                                style: const TextStyle(fontSize: 14)),
                            onPressed: () => setState(() {
                              final cur = _r.jobs[i].details.trim();
                              _r.jobs[i].details =
                                  cur.isEmpty ? b : '$cur $b';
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
                        (v) => _r.education[i].degree = v),
                    _smallField(context.tr('school'), _r.education[i].school,
                        (v) => _r.education[i].school = v),
                    _smallField(context.tr('gradYear'), _r.education[i].year,
                        (v) => _r.education[i].year = v,
                        type: TextInputType.number),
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

  Widget _templateStep(String lang) {
    final pro = ref.watch(billingProvider).pro;
    final state = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    return _page(
      title: context.tr('qTemplate'),
      child: Column(
        children: [
          for (final t in ResumeTemplate.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () async {
                  if (notifier.templateUnlocked(_r.id, t, pro: pro)) {
                    setState(() => _r.template = t);
                    _save();
                    return;
                  }
                  // Locked: rewarded video unlocks it once, or Pro.
                  final earned =
                      await ref.read(rewardedAdRunnerProvider)();
                  if (!mounted) return;
                  if (earned) {
                    notifier.unlockTemplate(_r.id, t);
                    setState(() => _r.template = t);
                    _save();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(context.tr('rewardedDone'))));
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(context.tr('rewardedFail'))));
                    if (mounted) showPaywall(context);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _r.template == t
                          ? Brand.tealLight
                          : const Color(0xFFD5DEDB),
                      width: _r.template == t ? 2.8 : 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 70,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border:
                              Border.all(color: const Color(0xFFD5DEDB)),
                        ),
                        child: Column(
                          children: [
                            Container(
                              height: 18,
                              decoration: BoxDecoration(
                                color: Brand.templateAccent(t),
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(8)),
                              ),
                            ),
                            const SizedBox(height: 6),
                            for (var i = 0; i < 3; i++)
                              Container(
                                margin: const EdgeInsets.fromLTRB(7, 0, 7, 5),
                                height: 5,
                                color: const Color(0xFFD5DEDB),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.tr(t.labelKey),
                                style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800)),
                            Text(
                              t.isFree
                                  ? context.tr('free')
                                  : notifier.templateUnlocked(_r.id, t,
                                          pro: pro)
                                      ? context.tr('pro')
                                      : '${context.tr('pro')} • ${context.tr('watchAdUnlock')}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: t.isFree
                                    ? Brand.tealLight
                                    : Brand.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_r.template == t)
                        const Icon(Icons.check_circle,
                            color: Brand.tealLight, size: 34)
                      else if (!notifier.templateUnlocked(_r.id, t, pro: pro))
                        const Icon(Icons.lock, color: Brand.orange, size: 30),
                    ],
                  ),
                ),
              ),
            ),
          // Keep state referenced so unlocks rebuild this page.
          if (state.rewardedTemplateUnlocks.isEmpty)
            const SizedBox.shrink(),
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
        children: [
          Stack(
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
          const SizedBox(height: 18),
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
                  context.tr(item.pass ? item.key : '${item.key}Fix'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700),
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
          if (!pro) ...[
            const SizedBox(height: 12),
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
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.tr('exported'))));
              // Natural break after a completed export; capped, Pro-free.
              FullscreenAds.maybeShowInterstitial();
              // Value moment: a finished export. Never at launch.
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
