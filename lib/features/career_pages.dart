import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/ads/rewarded_ad.dart';
import '../core/ai/ai_service.dart';
import '../core/billing/billing.dart';
import '../core/l10n/strings.dart';
import '../core/state/app_state.dart';
import 'paywall_page.dart';
import 'ui.dart';

/// Offline ready-text banks (EN + AR) for interview practice and
/// employer outreach. AI improves them when available; the bank
/// always works offline. No account, no placeholder, no dead button.
const _interviewBankEn = '''
Q: Tell me about yourself.
A: I have experience in this work and I enjoy helping customers. My strong skills are [your skill] and [your skill]. I am looking for a team where I can grow and give good results.

Q: Why should we hire you?
A: I work hard, I learn fast, and I care about quality. In my last job I helped [number] customers every day and my manager trusted me with important tasks.

Q: What is your biggest strength?
A: I stay calm under pressure and I solve problems step by step. Customers and teammates can depend on me.

Q: What is your weakness?
A: I used to check my work too many times. Now I plan first, work, then check once at the end. My speed is better and quality stayed high.

Q: Where do you see yourself in 3 years?
A: Growing with this company, with more responsibility and stronger skills. I want to become one of the best in this role.
''';

const _interviewBankAr = '''
Q: حدثني عن نفسك.
A: لدي خبرة في هذا العمل وأحب مساعدة الزبائن. مهاراتي القوية هي [مهارتك] و[مهارتك]. أبحث عن فريق أنمو فيه وأعطي نتائج جيدة.

Q: لماذا نوظفك؟
A: أعمل بجد، أتعلم بسرعة، وأهتم بالجودة. في عملي السابق ساعدت [العدد] زبون كل يوم، ومديري وثق بي في مهام مهمة.

Q: ما أكبر نقاط قوتك؟
A: أبقى هادئا تحت الضغط وأحل المشاكل خطوة خطوة. الزبائن والزملاء يستطيعون الاعتماد علي.

Q: ما نقطة ضعفك؟
A: كنت أراجع عملي مرات كثيرة. الآن أخطط أولا، أعمل، ثم أراجع مرة واحدة في النهاية. سرعتي تحسنت والجودة بقيت عالية.

Q: أين ترى نفسك بعد 3 سنوات؟
A: أنمو مع هذه الشركة، بمسؤولية أكبر ومهارات أقوى. أريد أن أكون من الأفضل في هذا العمل.
''';

const _outreachBankEn = '''
Hello [Name],

I saw that [Company] is hiring, and I would love to apply. I have experience in this work, I learn fast, and I care about good results for customers.

My resume is attached. I would be happy to talk for 10 minutes at a time that suits you.

Thank you for your time.
[Your Name]
''';

const _outreachBankAr = '''
مرحبا [الاسم]،

رأيت أن [الشركة] توظف، وأحب أن أقدم. لدي خبرة في هذا العمل، أتعلم بسرعة، وأهتم بالنتائج الجيدة للزبائن.

سيرتي الذاتية مرفقة. يسعدني التحدث 10 دقائق في وقت يناسبك.

شكرا لوقتك.
[اسمك]
''';

/// One simple step-by-step tool page: job + your words -> ready
/// text (offline bank) -> optional AI improve (same free-once /
/// rewarded / Pro rules) -> copy/share.
class CareerToolPage extends ConsumerStatefulWidget {
  const CareerToolPage({super.key, required this.kind});

  /// interview | outreach
  final String kind;

  @override
  ConsumerState<CareerToolPage> createState() => _CareerToolPageState();
}

class _CareerToolPageState extends ConsumerState<CareerToolPage> {
  final _job = TextEditingController();
  final _words = TextEditingController();
  String _result = '';
  bool _busy = false;

  bool get _isInterview => widget.kind == 'interview';

  @override
  void dispose() {
    _job.dispose();
    _words.dispose();
    super.dispose();
  }

  void _snack(String key) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content:
              Text(context.tr(key), style: const TextStyle(fontSize: 17))),
    );
  }

  void _generate() {
    final lang = ref.read(appStateProvider).lang;
    setState(() {
      _result = _isInterview
          ? (lang == 'ar' ? _interviewBankAr : _interviewBankEn).trim()
          : (lang == 'ar' ? _outreachBankAr : _outreachBankEn).trim();
    });
  }

  Future<void> _improveWithAi() async {
    final lang = ref.read(appStateProvider).lang;
    final pro = ref.read(billingProvider).pro;
    final notifier = ref.read(appStateProvider.notifier);
    final input = [
      if (_job.text.trim().isNotEmpty) 'Job: ${_job.text.trim()}',
      if (_words.text.trim().isNotEmpty) _words.text.trim(),
      if (_result.isNotEmpty) _result,
    ].join('\n');
    if (input.trim().length < 8) {
      _snack('aiWriteFirst');
      return;
    }
    if (!notifier.aiAllowed(pro: pro)) {
      final earned = await ref.read(rewardedAdRunnerProvider)();
      if (!mounted) return;
      if (earned) {
        notifier.grantAiBonus();
        _snack('rewardedDone');
      } else {
        _snack('aiNoUses');
        await showPaywall(context);
        return;
      }
    }
    setState(() => _busy = true);
    final result = await AiService(ref.read(prefsProvider)).improve(
      task: widget.kind,
      lang: lang,
      text: input,
      jobTitle: _job.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!result.ok) {
      _snack(result.error == 'not_configured' ? 'aiNotReady' : 'aiOffline');
      if (_result.isEmpty) _generate();
      return;
    }
    final before = _result.isEmpty ? input : _result;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.tr('aiButton')),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dialogContext.tr('aiBefore'),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(before, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              Text(dialogContext.tr('aiAfter'),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(result.text!, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.tr('aiKeepMine')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(dialogContext.tr('aiAccept')),
          ),
        ],
      ),
    );
    notifier.recordAiUse();
    if (accepted == true) {
      setState(() => _result = result.text!);
    } else if (_result.isEmpty) {
      _generate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pro = ref.watch(billingProvider).pro;
    final left =
        ref.watch(appStateProvider.notifier).aiUsesLeft(pro: pro);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(
            _isInterview ? 'interviewTitle' : 'outreachTitle')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text(
            context.tr(_isInterview ? 'interviewTitle' : 'outreachTitle'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            context.tr(_isInterview ? 'interviewBody' : 'outreachBody'),
            style: const TextStyle(fontSize: 18, height: 1.45),
          ),
          const SizedBox(height: 22),
          Text(context.tr('qInterviewJob'),
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          TextField(
            controller: _job,
            style: const TextStyle(fontSize: 20),
            decoration: InputDecoration(hintText: context.tr('qJobHint')),
          ),
          const SizedBox(height: 20),
          Text(
            context.tr(_isInterview ? 'qInterviewExp' : 'qOutreachWho'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _words,
            maxLines: 5,
            style: const TextStyle(fontSize: 19, height: 1.5),
            decoration: InputDecoration(
              hintText:
                  context.tr(_isInterview ? 'interviewHint' : 'outreachHint'),
            ),
          ),
          const SizedBox(height: 20),
          BigButton(
            key: Key('career-generate-${widget.kind}'),
            label: context.tr(_isInterview ? 'getQuestions' : 'getMessage'),
            icon: _isInterview ? Icons.record_voice_over : Icons.mail,
            color: Brand.teal,
            onPressed: _generate,
          ),
          const SizedBox(height: 14),
          BigButton(
            key: Key('career-ai-${widget.kind}'),
            label: context.tr('aiButton'),
            icon: Icons.auto_awesome,
            color: Brand.violet,
            onPressed: _busy ? () {} : _improveWithAi,
          ),
          const SizedBox(height: 8),
          Text(
            pro
                ? context.tr('aiProCap')
                : left > 0
                    ? context.tr('aiFreeUse')
                    : context.tr('aiWatchAd'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: Color(0xFF5B6B78)),
          ),
          if (_busy) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_result.isNotEmpty) ...[
            const SizedBox(height: 22),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: SelectableText(_result,
                    style: const TextStyle(fontSize: 18, height: 1.55)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: _result));
                      if (mounted) _snack('copied');
                    },
                    icon: const Icon(Icons.copy, size: 24),
                    label: Text(context.tr('copyText')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => SharePlus.instance
                        .share(ShareParams(text: _result)),
                    icon: const Icon(Icons.share, size: 24),
                    label: Text(context.tr('shareText')),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
