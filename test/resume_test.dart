import 'package:airesumebuilder_atscv/core/ads/ad_config.dart';
import 'package:airesumebuilder_atscv/core/billing/billing.dart';
import 'package:airesumebuilder_atscv/core/config/app_config.dart';
import 'package:airesumebuilder_atscv/core/model/resume.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty resume scores low, full resume scores high', () {
    final empty = Resume(id: '1');
    expect(atsReport(empty).score, lessThan(20));

    final full = Resume(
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
          toYear: '',
          details: categoryById('sales').bulletsEn.join(' '),
        ),
      ],
      education: [
        EduEntry(school: 'Al Amal High School', degree: 'Diploma', year: '2021'),
      ],
      skills: categoryById('sales').skillsEn.take(8).toList(),
      languages: [LangEntry(name: 'Arabic', level: 3)],
    );
    final report = atsReport(full);
    expect(report.score, greaterThanOrEqualTo(90),
        reason: 'failed: ${report.failed.map((i) => i.key).toList()}');
  });

  test('resume json round-trips', () {
    final r = Resume(
      id: 'x',
      name: 'Omar',
      jobs: [JobEntry(title: 'Driver', fromYear: '2020')],
      skills: ['Safe driving'],
      template: ResumeTemplate.bold,
    );
    final back = Resume.fromJson(r.toJson());
    expect(back.name, 'Omar');
    expect(back.jobs.single.title, 'Driver');
    expect(back.skills, ['Safe driving']);
    expect(back.template, ResumeTemplate.bold);
  });

  test('every category has smart suggestions in both languages', () {
    for (final c in jobCategories) {
      expect(c.summariesEn.length, greaterThanOrEqualTo(3), reason: c.id);
      expect(c.summariesAr.length, greaterThanOrEqualTo(3), reason: c.id);
      expect(c.skillsEn.length, greaterThanOrEqualTo(10), reason: c.id);
      expect(c.skillsAr.length, greaterThanOrEqualTo(10), reason: c.id);
      expect(c.bulletsEn.length, greaterThanOrEqualTo(4), reason: c.id);
      expect(c.bulletsAr.length, greaterThanOrEqualTo(4), reason: c.id);
    }
  });

  test('placeholder monetization is honest, never faked', () {
    // RevenueCat project deleted: keys empty until recreated. AdMob
    // records are real (run 52113139461); test units only behind ADS_TEST.
    expect(BillingConfig.androidKey, isEmpty);
    expect(BillingConfig.iosKey, isEmpty);
    expect(AdConfig.isConfigured, isTrue);
    expect(AdConfig.isReal(AdConfig.androidAppId), isTrue);
    expect(AdConfig.isReal(AdConfig.iosNativeUnitId), isTrue);
  });

  test('contact by market and identity', () {
    expect(AppConfig.packageName, 'com.roidnet.airesumebuilder.atscv');
    final ar = Uri.decodeComponent(AppConfig.getWhatsappUrl('ar'));
    expect(ar, contains('أرغب في الاستفسار عن خدمات تطوير التطبيقات'));
    final en = Uri.decodeComponent(AppConfig.getWhatsappUrl('en'));
    expect(en, contains('I need help with'));
    expect(en, isNot(contains('development services')));
  });
}
