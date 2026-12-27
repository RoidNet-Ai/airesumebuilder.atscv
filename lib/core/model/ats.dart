import 'content.dart';
import 'resume.dart';

/// One ATS checklist item. [key] is the pass text key; [fixKey] is the
/// exact fix text key (too-short and too-long are different fixes).
class AtsItem {
  const AtsItem({
    required this.key,
    required this.fixKey,
    required this.pass,
    required this.step,
    required this.weight,
  });

  final String key;
  final String fixKey;
  final bool pass;
  final int step;
  final int weight;
}

class AtsReport {
  const AtsReport(this.score, this.items, {required this.words});

  final int score;
  final List<AtsItem> items;
  final int words;

  List<AtsItem> get failed => items.where((i) => !i.pass).toList();
}

const List<String> _actionVerbsEn = [
  'built', 'led', 'grew', 'increased', 'reduced', 'saved', 'launched',
  'managed', 'trained', 'helped', 'served', 'sold', 'fixed', 'designed',
  'planned', 'organized', 'organised', 'delivered', 'improved', 'created',
  'handled', 'prepared', 'taught', 'cared', 'drove', 'repaired',
  'installed', 'checked', 'kept', 'reached', 'achieved', 'developed',
  'supported', 'answered', 'processed', 'completed', 'maintained',
  'coordinated', 'supervised', 'negotiated', 'automated', 'wrote',
];

const List<String> _actionVerbsAr = [
  'بنيت', 'قدت', 'زدت', 'قللت', 'وفّرت', 'وفرت', 'أطلقت', 'أدرت', 'دربت',
  'ساعدت', 'خدمت', 'بعت', 'أصلحت', 'صممت', 'خططت', 'نظمت', 'سلّمت',
  'سلمت', 'حسّنت', 'حسنت', 'أنشأت', 'تعاملت', 'أعددت', 'درّست', 'درست',
  'اعتنيت', 'قدت', 'ركّبت', 'فحصت', 'حافظت', 'حققت', 'طوّرت', 'طورت',
  'دعمت', 'أجبت', 'أكملت', 'أنهيت', 'نسقت', 'أشرفت', 'كتبت', 'نميت',
  'عملت', 'رعيت', 'جهزت', 'حضّرت', 'حضرت', 'تابع', 'تابعت',
];

bool _startsWithActionVerb(String bullet) {
  final first = bullet
      .trim()
      .replaceAll(RegExp(r'^[-•*\s]+'), '')
      .split(RegExp(r'\s+'))
      .first
      .toLowerCase()
      .replaceAll(RegExp(r'[.,:;]'), '');
  return _actionVerbsEn.contains(first) || _actionVerbsAr.contains(first);
}

bool _hasRealNumber(String bullet) {
  // A digit or % that is not inside a [placeholder].
  final withoutPlaceholders = bullet.replaceAll(RegExp(r'\[[^\]]*\]'), '');
  return RegExp(r'[0-9]').hasMatch(withoutPlaceholders) ||
      withoutPlaceholders.contains('%');
}

/// Corrected ATS check. Length is counted across the WHOLE resume.
/// Too short => add bullets/achievements/skills (never "shorten").
/// Too long => shorten. Guidance follows experience: 1 page early
/// career, 2 pages is fine when experienced.
AtsReport atsReport(Resume r) {
  final emailOk =
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(r.email.trim());
  final phoneDigits = r.phone.replaceAll(RegExp(r'[^0-9]'), '');
  final cat = categoryById(r.categoryId);
  final haystack = r.allText.toLowerCase();
  final keywordHits = cat.skillsEn
          .where((s) => haystack.contains(s.toLowerCase()))
          .length +
      cat.skillsAr.where((s) => haystack.contains(s)).length;
  final jobs = r.jobs.where((j) => j.title.trim().isNotEmpty).toList();
  final bullets = [for (final j in jobs) ...j.effectiveBullets];
  final hasDates = jobs.isNotEmpty &&
      jobs.every((j) => RegExp(r'^[0-9]{4}$').hasMatch(j.fromYear.trim()));
  final words = r.wordCount;
  final experienced = r.experienceYears >= 5 || jobs.length >= 3;
  final minWords = experienced ? 320 : 220;
  final maxWords = experienced ? 1050 : 750;
  final tooShort = words < minWords;
  final tooLong = words > maxWords;
  final summaryWords =
      r.summary.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  final verbBullets = bullets.where(_startsWithActionVerb).length;
  final numberBullets = bullets.where(_hasRealNumber).length;

  AtsItem item(String key, String fixKey, bool pass, int step, int weight) =>
      AtsItem(key: key, fixKey: fixKey, pass: pass, step: step, weight: weight);

  final items = <AtsItem>[
    item('atsName', 'atsNameFix', r.name.trim().length >= 3, stepName, 5),
    item('atsJob', 'atsJobFix', r.jobTitle.trim().length >= 3, stepJob, 5),
    item('atsEmail', 'atsEmailFix', emailOk, stepContact, 7),
    item('atsPhone', 'atsPhoneFix', phoneDigits.length >= 7, stepContact, 5),
    item(
        'atsSummary',
        summaryWords > 70 ? 'atsSummaryLongFix' : 'atsSummaryFix',
        summaryWords >= 18 && summaryWords <= 70,
        stepSummary,
        9),
    item('atsExp', 'atsExpFix', jobs.isNotEmpty, stepExperience, 11),
    item(
        'atsBullets',
        'atsBulletsFix',
        bullets.length >= 3,
        stepExperience,
        8),
    item(
        'atsVerbs',
        'atsVerbsFix',
        bullets.isNotEmpty && verbBullets * 2 >= bullets.length,
        stepExperience,
        6),
    item('atsNumbers', 'atsNumbersFix', numberBullets >= 2, stepExperience, 6),
    item(
        'atsSkills',
        r.skills.length > 14 ? 'atsSkillsManyFix' : 'atsSkillsFix',
        r.skills.length >= 8 && r.skills.length <= 14,
        stepSkills,
        9),
    item('atsKeywords', 'atsKeywordsFix', keywordHits >= 4, stepSkills, 9),
    item('atsDates', 'atsDatesFix', hasDates, stepExperience, 6),
    item(
        'atsEdu',
        'atsEduFix',
        r.education.any(
            (e) => e.school.trim().isNotEmpty || e.degree.trim().isNotEmpty),
        stepEducation,
        5),
    item(
      'atsLength',
      tooShort
          ? 'atsTooShortFix'
          : tooLong
              ? 'atsTooLongFix'
              : 'atsLengthFix',
      !tooShort && !tooLong,
      tooShort ? stepExperience : stepSummary,
      9,
    ),
  ];
  final score = items.where((i) => i.pass).fold(0, (a, i) => a + i.weight);
  return AtsReport(score, items, words: words);
}

/// Honest job-description keyword match: words the ad repeats, split
/// into matched / missing against the resume text. No fake percent:
/// percent is matched / total keywords found.
class KeywordMatch {
  const KeywordMatch(this.matched, this.missing);

  final List<String> matched;
  final List<String> missing;

  int get percent {
    final total = matched.length + missing.length;
    if (total == 0) return 0;
    return (matched.length * 100 / total).round();
  }
}

const Set<String> _stopwords = {
  'the', 'and', 'for', 'with', 'you', 'your', 'are', 'will', 'have', 'has',
  'this', 'that', 'from', 'our', 'who', 'can', 'all', 'job', 'work', 'team',
  'experience', 'years', 'year', 'skills', 'skill', 'ability', 'strong',
  'good', 'great', 'looking', 'join', 'help', 'using', 'use', 'used',
  'في', 'من', 'إلى', 'على', 'أن', 'إن', 'ما', 'لا', 'هو', 'هي', 'مع',
  'عن', 'بعد', 'عند', 'لدى', 'بين', 'غير', 'أي', 'كل', 'يكون', 'تكون',
  'العمل', 'خبرة', 'سنوات', 'مهارات', 'قدرة', 'جيد', 'فريق',
};

KeywordMatch keywordMatch(Resume r, String jobDescription) {
  final freq = <String, int>{};
  for (final raw in jobDescription.toLowerCase().split(RegExp(r'[^a-z0-9+#\u0600-\u06FF]+'))) {
    final w = raw.trim();
    if (w.length < 3 || _stopwords.contains(w)) continue;
    if (RegExp(r'^[0-9]+$').hasMatch(w)) continue;
    freq[w] = (freq[w] ?? 0) + 1;
  }
  final keywords = freq.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final top = keywords.take(30).map((e) => e.key).toList();
  final haystack = r.allText.toLowerCase();
  final matched = <String>[];
  final missing = <String>[];
  for (final k in top) {
    (haystack.contains(k) ? matched : missing).add(k);
  }
  return KeywordMatch(matched, missing);
}
