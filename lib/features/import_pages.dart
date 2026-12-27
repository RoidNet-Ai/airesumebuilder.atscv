import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/ads/rewarded_ad.dart';
import '../core/ai/ai_service.dart';
import '../core/billing/billing.dart';
import '../core/import/cv_import.dart';
import '../core/l10n/strings.dart';
import '../core/model/resume.dart';
import '../core/state/app_state.dart';
import 'paywall_page.dart';
import 'ui.dart';
import 'wizard_page.dart';

/// Pick a CV file and extract its text on-device. Returns null when
/// the user cancels or no text could be read (UI shows importNone).
Future<({String name, String text})?> pickCvText() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'docx', 'txt'],
    withData: true,
  );
  final file = result?.files.singleOrNull;
  if (file == null || file.bytes == null) return null;
  final text = extractCvText(file.bytes!, file.name);
  return (name: file.name, text: text);
}

String _newId() => DateTime.now().millisecondsSinceEpoch.toString();

/// Import old CV: extract -> simple parse (free) or smart AI parse
/// (counts as the AI use) -> review what was found -> wizard.
/// Never silently overwrites: it creates a NEW resume after review.
class ImportPage extends ConsumerStatefulWidget {
  const ImportPage({super.key});

  @override
  ConsumerState<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends ConsumerState<ImportPage> {
  bool _busy = false;
  Resume? _found;
  String _fileName = '';

  Future<void> _pick({required bool smart}) async {
    setState(() => _busy = true);
    try {
      final picked = await pickCvText();
      if (!mounted) return;
      if (picked == null) return;
      if (picked.text.trim().length < 30) {
        _snack('importNone');
        return;
      }
      var resume = parseCvText(picked.text, id: _newId());
      if (smart) {
        resume = await _smartParse(resume, picked.text) ?? resume;
      }
      if (!mounted) return;
      setState(() {
        _found = resume;
        _fileName = picked.name;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// AI structuring. Counts as one AI use only on success; on any
  /// failure the simple parse is used and nothing is charged.
  Future<Resume?> _smartParse(Resume base, String text) async {
    final pro = ref.read(billingProvider).pro;
    final notifier = ref.read(appStateProvider.notifier);
    if (!notifier.aiAllowed(pro: pro)) {
      final earned = await ref.read(rewardedAdRunnerProvider)();
      if (!mounted) return null;
      if (earned) {
        notifier.grantAiBonus();
      } else {
        _snack('aiNoUses');
        await showPaywall(context);
        return null;
      }
    }
    final lang = ref.read(appStateProvider).lang;
    final result = await AiService(ref.read(prefsProvider)).improve(
      task: 'structure',
      lang: lang,
      text: text,
    );
    if (!result.ok) {
      if (mounted) _snack('aiOffline');
      return null;
    }
    try {
      var jsonText = result.text!.trim();
      final start = jsonText.indexOf('{');
      final end = jsonText.lastIndexOf('}');
      if (start < 0 || end <= start) return null;
      jsonText = jsonText.substring(start, end + 1);
      final json = jsonDecode(jsonText) as Map<String, dynamic>;
      notifier.recordAiUse();
      return applyStructuredJson(base, json);
    } catch (_) {
      return null;
    }
  }

  void _snack(String key) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr(key), style: const TextStyle(fontSize: 17))),
    );
  }

  Future<void> _use() async {
    final resume = _found!;
    final pro = ref.read(billingProvider).pro;
    final saved = ref.read(appStateProvider.notifier).saveResume(resume, pro: pro);
    if (!mounted) return;
    if (!saved) {
      await showPaywall(context);
      return;
    }
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => WizardPage(resume: resume)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('importTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text(context.tr('importTitle'),
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(context.tr('importBody'),
              style: const TextStyle(fontSize: 18, height: 1.45)),
          const SizedBox(height: 8),
          Text(context.tr('importAiNote'),
              style: const TextStyle(fontSize: 15, color: Color(0xFF5B6B78))),
          const SizedBox(height: 22),
          if (_busy) const Center(child: CircularProgressIndicator()),
          if (!_busy && found == null) ...[
            BigButton(
              key: const Key('import-simple'),
              label: context.tr('importSimple'),
              icon: Icons.upload_file,
              color: Brand.teal,
              onPressed: () => _pick(smart: false),
            ),
            const SizedBox(height: 14),
            BigButton(
              key: const Key('import-smart'),
              label: context.tr('importSmart'),
              icon: Icons.auto_awesome,
              color: Brand.violet,
              onPressed: () => _pick(smart: true),
            ),
          ],
          if (found != null) ...[
            Text(_fileName,
                style: const TextStyle(fontSize: 15, color: Color(0xFF5B6B78))),
            const SizedBox(height: 10),
            Text(context.tr('importFound'),
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            FoundFields(resume: found),
            const SizedBox(height: 22),
            BigButton(
              key: const Key('import-use'),
              label: context.tr('importUse'),
              icon: Icons.check_circle,
              color: Brand.orange,
              onPressed: _use,
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => setState(() => _found = null),
              child: Text(context.tr('importCancel'),
                  style: const TextStyle(fontSize: 18)),
            ),
          ],
        ],
      ),
    );
  }
}

/// What extraction found, shown before anything is saved.
class FoundFields extends StatelessWidget {
  const FoundFields({super.key, required this.resume});

  final Resume resume;

  @override
  Widget build(BuildContext context) {
    final r = resume;
    Widget row(String key, String value) {
      if (value.trim().isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr(key),
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Brand.teal)),
            Text(value, style: const TextStyle(fontSize: 18, height: 1.4)),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            row('foundName', r.name),
            row('foundJob', r.jobTitle),
            row('foundContact',
                [r.email, r.phone, r.city, r.linkedin, r.website]
                    .where((e) => e.trim().isNotEmpty)
                    .join('  |  ')),
            row('foundSummary', r.summary),
            row(
                'foundJobs',
                r.jobs
                    .map((j) =>
                        '${j.title}${j.company.isEmpty ? '' : ' - ${j.company}'}'
                        '${j.fromYear.isEmpty ? '' : ' (${j.fromYear}-${j.toYear.isEmpty ? 'now' : j.toYear})'}'
                        ' • ${j.effectiveBullets.length}')
                    .join('\n')),
            row(
                'foundEdu',
                r.education
                    .map((e) => '${e.degree} ${e.school} ${e.year}'.trim())
                    .join('\n')),
            row('foundSkills', r.skills.join(', ')),
            row('foundLangs', r.languages.map((l) => l.name).join(', ')),
            row('foundProjects', r.projects.map((p) => p.title).join('\n')),
            row('foundCerts', r.certifications.join('\n')),
            row('foundAch', r.achievements.join('\n')),
          ],
        ),
      ),
    );
  }
}

/// Standalone ATS checker for an uploaded CV. Same extraction and
/// same ATS engine as the wizard, so scores match. One big button
/// imports it into the builder to fix.
class CheckPage extends ConsumerStatefulWidget {
  const CheckPage({super.key});

  @override
  ConsumerState<CheckPage> createState() => _CheckPageState();
}

class _CheckPageState extends ConsumerState<CheckPage> {
  bool _busy = false;
  Resume? _resume;
  KeywordMatch? _match;
  final _jobAd = TextEditingController();

  @override
  void dispose() {
    _jobAd.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final picked = await pickCvText();
      if (!mounted || picked == null) return;
      if (picked.text.trim().length < 30) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(context.tr('importNone'),
                  style: const TextStyle(fontSize: 17))),
        );
        return;
      }
      setState(() {
        _resume = parseCvText(picked.text, id: _newId());
        _match = null;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _improve() async {
    final resume = _resume!;
    final pro = ref.read(billingProvider).pro;
    final saved =
        ref.read(appStateProvider.notifier).saveResume(resume, pro: pro);
    if (!mounted) return;
    if (!saved) {
      await showPaywall(context);
      return;
    }
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => WizardPage(resume: resume)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resume = _resume;
    final report = resume == null ? null : atsReport(resume);
    final color = report == null
        ? Brand.teal
        : report.score >= 80
            ? const Color(0xFF12805C)
            : report.score >= 55
                ? Brand.orange
                : Colors.red;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('checkTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text(context.tr('checkTitle'),
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(context.tr('checkBody'),
              style: const TextStyle(fontSize: 18, height: 1.45)),
          const SizedBox(height: 22),
          if (_busy) const Center(child: CircularProgressIndicator()),
          if (!_busy && resume == null)
            BigButton(
              key: const Key('check-pick'),
              label: context.tr('chooseFile'),
              icon: Icons.fact_check,
              color: Brand.teal,
              onPressed: _pick,
            ),
          if (resume != null && report != null) ...[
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
                      Text(context.tr('checkScore'),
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
                style:
                    const TextStyle(fontSize: 16, color: Color(0xFF5B6B78))),
            const SizedBox(height: 16),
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
                ),
              ),
            const SizedBox(height: 20),
            Text(context.tr('jobAdTitle'),
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            TextField(
              controller: _jobAd,
              maxLines: 5,
              style: const TextStyle(fontSize: 17, height: 1.45),
              decoration: InputDecoration(hintText: context.tr('jobAdHint')),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () =>
                  setState(() => _match = keywordMatch(resume, _jobAd.text)),
              icon: const Icon(Icons.search, size: 26),
              label: Text(context.tr('jobAdCheck')),
            ),
            if (_match != null) ...[
              const SizedBox(height: 14),
              Text('${_match!.percent}%',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      color: color)),
              const SizedBox(height: 8),
              Text(context.tr('jobAdMatched'),
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF12805C))),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in _match!.matched)
                    Chip(
                        label: Text(k),
                        backgroundColor: const Color(0xFFE6F4EA)),
                ],
              ),
              const SizedBox(height: 12),
              Text(context.tr('jobAdMissing'),
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.red)),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in _match!.missing)
                    Chip(
                        label: Text(k),
                        backgroundColor: const Color(0xFFFDECEA)),
                ],
              ),
            ],
            const SizedBox(height: 24),
            BigButton(
              key: const Key('check-improve'),
              label: context.tr('improveNow'),
              icon: Icons.auto_awesome,
              color: Brand.orange,
              onPressed: _improve,
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: _pick,
              child: Text(context.tr('checkAgain'),
                  style: const TextStyle(fontSize: 18)),
            ),
          ],
        ],
      ),
    );
  }
}
