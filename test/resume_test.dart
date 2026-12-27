import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:airesumebuilder_atscv/core/ads/ad_config.dart';
import 'package:airesumebuilder_atscv/core/billing/billing.dart';
import 'package:airesumebuilder_atscv/core/config/app_config.dart';
import 'package:airesumebuilder_atscv/core/import/cv_import.dart';
import 'package:airesumebuilder_atscv/core/model/resume.dart';
import 'package:flutter_test/flutter_test.dart';

Resume richResume() => Resume(
      id: '2',
      name: 'Sara Ahmad',
      jobTitle: 'Sales Assistant',
      categoryId: 'sales',
      email: 'sara@mail.com',
      phone: '+90 555 123 4567',
      city: 'Istanbul',
      summary: categoryById('sales').summariesEn.first,
      jobs: [
        JobEntry(
          title: 'Sales Assistant',
          company: 'Al Noor Store',
          fromYear: '2022',
          bullets: [
            'Helped 40 customers every day and answered product questions',
            'Increased repeat sales by 15 percent with honest advice',
            'Trained 3 new team members on the cash register',
            'Kept shelves full and clean during busy weekends',
          ],
        ),
        JobEntry(
          title: 'Cashier',
          company: 'City Market',
          fromYear: '2020',
          toYear: '2022',
          bullets: [
            'Handled cash payments for 120 customers daily with no shortage',
            'Reduced queue time by 20 percent at peak hours',
            'Solved price problems calmly at the till',
          ],
        ),
      ],
      education: [
        EduEntry(school: 'Al Amal High School', degree: 'Diploma', year: '2021'),
      ],
      skills: categoryById('sales').skillsEn.take(10).toList(),
      languages: [
        LangEntry(name: 'Arabic', level: 3),
        LangEntry(name: 'English', level: 2),
      ],
      certifications: ['Customer Service Course 2023'],
    );

void main() {
  test('empty resume scores low, rich resume scores high', () {
    expect(atsReport(Resume(id: '1')).score, lessThan(20));
    final report = atsReport(richResume());
    expect(report.score, greaterThanOrEqualTo(85),
        reason: 'failed: ${report.failed.map((i) => i.key).toList()}');
  });

  test('Muhammad case: very short resume says ADD more, never shorten', () {
    final short = Resume(
      id: 's',
      name: 'Muhammad',
      jobTitle: 'Sales',
      email: 'm@mail.com',
      summary: 'Good worker.',
      jobs: [JobEntry(title: 'Sales', company: 'Shop', details: 'Sold things.')],
      skills: ['Sales'],
    );
    final report = atsReport(short);
    final length = report.items.firstWhere((i) => i.key == 'atsLength');
    expect(length.pass, isFalse);
    expect(length.fixKey, 'atsTooShortFix');
    expect(length.fixKey, isNot('atsTooLongFix'));
    expect(length.step, stepExperience);
  });

  test('too long resume says shorten', () {
    final r = richResume();
    r.summary = List.filled(900, 'word').join(' ');
    final length =
        atsReport(r).items.firstWhere((i) => i.key == 'atsLength');
    expect(length.pass, isFalse);
    expect(length.fixKey, 'atsTooLongFix');
  });

  test('keyword match is honest matched/missing', () {
    final m = keywordMatch(
      richResume(),
      'Sales assistant needed. Customer service, cash register, '
      'inventory, driving license, Excel reports. Sales sales sales.',
    );
    expect(m.matched, contains('sales'));
    expect(m.missing, contains('inventory'));
    expect(m.percent, greaterThan(0));
    expect(m.percent, lessThan(100));
  });

  test('resume json round-trips new fields and migrates old template', () {
    final r = Resume(
      id: 'x',
      name: 'Omar',
      jobs: [JobEntry(title: 'Driver', fromYear: '2020', bullets: ['Drove 50 deliveries daily'])],
      skills: ['Safe driving'],
      templateId: 'bold',
      photoBase64: 'abc',
      showPhoto: false,
      contentLang: 'ar',
      projects: [ProjectEntry(title: 'App', details: 'Built it')],
      certifications: ['First Aid'],
      achievements: ['Best worker 2023'],
      coverLetter: 'Dear team',
      linkedin: 'linkedin.com/in/omar',
    );
    final back = Resume.fromJson(r.toJson());
    expect(back.name, 'Omar');
    expect(back.jobs.single.effectiveBullets, ['Drove 50 deliveries daily']);
    expect(back.templateId, 'bold');
    expect(back.photoBase64, 'abc');
    expect(back.showPhoto, isFalse);
    expect(back.contentLang, 'ar');
    expect(back.projects.single.title, 'App');
    expect(back.certifications, ['First Aid']);
    expect(back.coverLetter, 'Dear team');
    final old = Resume.fromJson({'id': 'y', 'template': 'basic'});
    expect(old.templateId, 'clean');
  });

  test('content library: 22 professions, rich EN+AR', () {
    expect(jobCategories.length, 22);
    for (final c in jobCategories) {
      expect(c.summariesEn.length, greaterThanOrEqualTo(6), reason: c.id);
      expect(c.summariesAr.length, greaterThanOrEqualTo(6), reason: c.id);
      expect(c.bulletsEn.length, greaterThanOrEqualTo(12), reason: c.id);
      expect(c.bulletsAr.length, greaterThanOrEqualTo(12), reason: c.id);
      expect(c.skillsEn.length, greaterThanOrEqualTo(20), reason: c.id);
      expect(c.skillsAr.length, greaterThanOrEqualTo(20), reason: c.id);
    }
  });

  test('24 templates, 6 free, ATS-safe hide photo', () {
    expect(resumeTemplates.length, 24);
    expect(resumeTemplates.where((t) => t.free).length, 6);
    expect(resumeTemplates.where((t) => t.atsSafe).length,
        greaterThanOrEqualTo(8));
    for (final t in resumeTemplates.where((t) => t.atsSafe)) {
      expect(t.photo, PhotoStyle.none, reason: t.id);
    }
    expect(resumeTemplates.map((t) => t.id).toSet().length, 24);
  });

  test('AI limits: free 1, rewarded +1, Pro 50/day', () {
    expect(AppConfig.aiFreeUses, 1);
    expect(AppConfig.aiRewardedBonus, 1);
    expect(AppConfig.aiProDailyLimit, 50);
  });

  test('import parser EN sample', () {
    const text = '''
Sara Ahmad
Sales Assistant
sara@mail.com +90 555 123 4567 Istanbul
Summary
Sales assistant with 3 years experience helping customers.
Experience
Sales Assistant - Al Noor Store 2022 - Present
- Helped 40 customers every day
- Increased repeat sales by 15 percent
Cashier - City Market 2020 - 2022
- Handled cash for 120 customers daily
Education
Diploma - Al Amal High School 2021
Skills
Customer service, Cash handling, Negotiation, CRM software
Languages
Arabic (Native), English (Fluent)
''';
    final r = parseCvText(text, id: 'i1');
    expect(r.name, 'Sara Ahmad');
    expect(r.jobTitle, 'Sales Assistant');
    expect(r.email, 'sara@mail.com');
    expect(r.summary, contains('3 years'));
    expect(r.jobs.length, 2);
    expect(r.jobs.first.title, 'Sales Assistant');
    expect(r.jobs.first.company, contains('Al Noor'));
    expect(r.jobs.first.fromYear, '2022');
    expect(r.jobs.first.effectiveBullets.length, 2);
    expect(r.education.single.year, '2021');
    expect(r.skills.length, greaterThanOrEqualTo(4));
    expect(r.languages.length, 2);
  });

  test('import parser AR sample', () {
    const text = '''
سارة أحمد
مساعدة مبيعات
sara@mail.com
الملخص
مساعدة مبيعات بخبرة 3 سنوات في مساعدة الزبائن.
الخبرة
مساعدة مبيعات - محل النور 2022 - الآن
- ساعدت 40 زبونا كل يوم
التعليم
دبلوم - مدرسة الأمل 2021
المهارات
خدمة الزبائن, التعامل مع النقد, التفاوض
اللغات
العربية (لغة أم), الإنجليزية (بطلاقة)
''';
    final r = parseCvText(text, id: 'i2');
    expect(r.name, 'سارة أحمد');
    expect(r.email, 'sara@mail.com');
    expect(r.jobs.length, 1);
    expect(r.jobs.first.fromYear, '2022');
    expect(r.skills.length, 3);
    expect(r.languages.length, 2);
  });

  test('TXT and DOCX extraction', () {
    expect(extractCvText(Uint8List.fromList(utf8.encode('Hello CV')), 'a.txt'),
        'Hello CV');
    final archive = Archive()
      ..addFile(ArchiveFile(
        'word/document.xml',
        0,
        utf8.encode(
            '<w:document><w:body><w:p><w:r><w:t>Sara Ahmad</w:t></w:r></w:p>'
            '<w:p><w:r><w:t>Sales Assistant</w:t></w:r></w:p></w:body></w:document>'),
      ));
    final bytes = Uint8List.fromList(ZipEncoder().encode(archive));
    final text = extractCvText(bytes, 'cv.docx');
    expect(text, contains('Sara Ahmad'));
    expect(text, contains('Sales Assistant'));
  });

  test('placeholder monetization is honest, never faked', () {
    expect(BillingConfig.androidKey, isEmpty);
    expect(BillingConfig.iosKey, isEmpty);
    expect(AdConfig.isConfigured, isTrue);
    expect(AdConfig.isReal(AdConfig.androidAppId), isTrue);
  });

  test('contact by market and identity', () {
    expect(AppConfig.packageName, 'com.roidnet.airesumebuilder.atscv');
    expect(AppConfig.appStoreId, '6741753198');
    final ar = Uri.decodeComponent(AppConfig.getWhatsappUrl('ar'));
    expect(ar, contains('أرغب في الاستفسار عن خدمات تطوير التطبيقات'));
    final en = Uri.decodeComponent(AppConfig.getWhatsappUrl('en'));
    expect(en, contains('I need help with'));
    expect(en, isNot(contains('development services')));
  });
}
