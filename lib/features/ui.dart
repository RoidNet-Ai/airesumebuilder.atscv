import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../core/l10n/strings.dart';
import '../core/model/resume.dart';

/// Brand colors: deep teal + violet + warm orange, like the icon.
class Brand {
  Brand._();
  static const teal = Color(0xFF064E5C);
  static const tealLight = Color(0xFF0B7A6E);
  static const violet = Color(0xFF581CA8);
  static const orange = Color(0xFFFF7A1A);
  static const amber = Color(0xFFFFB000);
  static const ink = Color(0xFF14232E);
  static const paper = Color(0xFFF6F8F7);

}

ThemeData appTheme(String lang) {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.teal,
    primary: Brand.teal,
    secondary: Brand.orange,
    surface: Colors.white,
  );
  final font = lang == 'ar' ? 'Almarai' : 'Noto Sans';
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.paper,
    fontFamily: font,
    textTheme: TextTheme(
      headlineLarge: TextStyle(
          fontFamily: font,
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: Brand.ink,
          height: 1.15),
      headlineMedium: TextStyle(
          fontFamily: font,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: Brand.ink,
          height: 1.2),
      titleLarge: TextStyle(
          fontFamily: font,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Brand.ink),
      titleMedium: TextStyle(
          fontFamily: font,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: Brand.ink),
      bodyLarge: TextStyle(
          fontFamily: font, fontSize: 18, color: Brand.ink, height: 1.4),
      bodyMedium: TextStyle(
          fontFamily: font, fontSize: 16, color: Brand.ink, height: 1.4),
      bodySmall: TextStyle(
          fontFamily: font, fontSize: 14, color: const Color(0xFF5B6B78)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(62),
        textStyle: TextStyle(
            fontFamily: font, fontSize: 21, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        textStyle: TextStyle(
            fontFamily: font, fontSize: 19, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFD5DEDB), width: 1.6),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFD5DEDB), width: 1.6),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Brand.tealLight, width: 2.4),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE1E9E6)),
      ),
    ),
  );
}

/// The one big action button every page leads with.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: color == null
          ? null
          : FilledButton.styleFrom(backgroundColor: color),
      icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 26),
      label: Text(label),
    );
  }
}

/// Lively gradient header with soft circles, drawn in code.
class GradientHeader extends StatelessWidget {
  const GradientHeader({super.key, required this.child, this.height});

  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Brand.teal, Brand.violet],
        ),
      ),
      child: CustomPaint(
        painter: _CirclesPainter(),
        child: child,
      ),
    );
  }
}

class _CirclesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.10);
    canvas.drawCircle(Offset(size.width * 0.92, size.height * 0.05),
        size.width * 0.30, paint);
    canvas.drawCircle(
        Offset(size.width * 0.04, size.height * 1.02), size.width * 0.34, paint);
    final orange = Paint()..color = Brand.orange.withValues(alpha: 0.22);
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.96),
        size.width * 0.16, orange);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Live resume preview. Mirrors the PDF for the chosen template:
/// same layout family, colors, font and sections. [compact] renders
/// the live thumbnail used in the template picker (user's own data).
class ResumePreview extends StatelessWidget {
  const ResumePreview({
    super.key,
    required this.resume,
    required this.lang,
    this.compact = false,
    this.templateOverride,
  });

  final Resume resume;
  final String lang;
  final bool compact;

  /// Picker thumbnails render this template with the user's data
  /// without changing the saved choice.
  final ResumeTemplateDef? templateOverride;

  @override
  Widget build(BuildContext context) {
    final r = resume;
    final tpl = templateOverride ?? r.template;
    final d = tpl.density;
    final font = tpl.fontFor(lang);
    String t(String k) => Strings.of(lang, k);
    final contact = [
      if (r.email.trim().isNotEmpty) r.email.trim(),
      if (r.phone.trim().isNotEmpty) r.phone.trim(),
      if (r.city.trim().isNotEmpty) r.city.trim(),
      if (r.linkedin.trim().isNotEmpty) r.linkedin.trim(),
      if (r.website.trim().isNotEmpty) r.website.trim(),
    ].join('  |  ');

    TextStyle st(double size,
            {bool bold = false, Color? color, double height = 1.45}) =>
        TextStyle(
          fontFamily: font,
          fontSize: size * d,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
          color: color ?? Brand.ink,
          height: height,
        );

    Widget heading(String text) {
      final label = tpl.uppercaseHeadings && lang != 'ar'
          ? text.toUpperCase()
          : text;
      final title = Text(label,
          style: st(13, bold: true, color: tpl.accent, height: 1.2));
      return Padding(
        padding: EdgeInsets.only(top: 16 * d, bottom: 6 * d),
        child: switch (tpl.heading) {
          HeadingStyle.underline => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: 3),
                Container(height: 1.6, color: tpl.accent),
              ],
            ),
          HeadingStyle.bar => Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              color: tpl.accent.withValues(alpha: 0.12),
              child: title,
            ),
          HeadingStyle.pill => Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: tpl.accent,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(label,
                    style: st(12, bold: true, color: Colors.white, height: 1.2)),
              ),
            ),
          HeadingStyle.plain => title,
          HeadingStyle.sideRule => Row(
              children: [
                Container(width: 4, height: 18 * d, color: tpl.accent2),
                const SizedBox(width: 8),
                title,
              ],
            ),
        },
      );
    }

    Widget skillsWidget() {
      if (r.skills.isEmpty) return const SizedBox.shrink();
      return switch (tpl.skills) {
        SkillStyle.text =>
          Text(r.skills.join('  •  '), style: st(13, height: 1.55)),
        SkillStyle.chips => Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in r.skills)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: tpl.accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                        color: tpl.accent.withValues(alpha: 0.35)),
                  ),
                  child: Text(s, style: st(12, height: 1.2)),
                ),
            ],
          ),
        SkillStyle.twoColumn => Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              for (final s in r.skills)
                SizedBox(
                  width: 150,
                  child: Text('•  $s', style: st(13, height: 1.4)),
                ),
            ],
          ),
      };
    }

    List<Widget> mainSections({required bool sidebarMode}) {
      final jobs = r.jobs.where((j) => j.title.trim().isNotEmpty).toList();
      final edu = r.education
          .where((e) => e.school.trim().isNotEmpty || e.degree.trim().isNotEmpty)
          .toList();
      return [
        if (r.summary.trim().isNotEmpty) ...[
          heading(t('summary')),
          Text(r.summary.trim(), style: st(13.5)),
        ],
        if (jobs.isNotEmpty) ...[
          heading(t('experience')),
          for (final j in jobs)
            Padding(
              padding: EdgeInsets.only(bottom: 10 * d),
              child: tpl.layout == TemplateLayout.timeline
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 11,
                              height: 11,
                              decoration: BoxDecoration(
                                color: tpl.accent2,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Container(
                                width: 2,
                                height: 54 * d,
                                color: tpl.accent.withValues(alpha: 0.35)),
                          ],
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: _jobBlock(j, t, st)),
                      ],
                    )
                  : _jobBlock(j, t, st),
            ),
        ],
        if (r.projects.any((p) => p.title.trim().isNotEmpty)) ...[
          heading(t('projects')),
          for (final p in r.projects.where((p) => p.title.trim().isNotEmpty))
            Padding(
              padding: EdgeInsets.only(bottom: 8 * d),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title.trim(), style: st(14, bold: true)),
                  if (p.details.trim().isNotEmpty)
                    Text(p.details.trim(), style: st(13)),
                  if (p.link.trim().isNotEmpty)
                    Text(p.link.trim(),
                        style: st(12, color: tpl.accent)),
                ],
              ),
            ),
        ],
        if (edu.isNotEmpty) ...[
          heading(t('education')),
          for (final e in edu)
            Padding(
              padding: EdgeInsets.only(bottom: 6 * d),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      if (e.degree.trim().isNotEmpty) e.degree.trim(),
                      if (e.school.trim().isNotEmpty) e.school.trim(),
                    ].join(' - '),
                    style: st(14, bold: true),
                  ),
                  if (e.year.trim().isNotEmpty)
                    Text(e.year.trim(),
                        style: st(11.5, color: const Color(0xFF5B6B78))),
                ],
              ),
            ),
        ],
        if (!sidebarMode && r.skills.isNotEmpty) ...[
          heading(t('skills')),
          skillsWidget(),
        ],
        if (r.certifications.any((c) => c.trim().isNotEmpty)) ...[
          heading(t('certifications')),
          for (final c in r.certifications.where((c) => c.trim().isNotEmpty))
            Text('•  ${c.trim()}', style: st(13)),
        ],
        if (r.achievements.any((a) => a.trim().isNotEmpty)) ...[
          heading(t('achievements')),
          for (final a in r.achievements.where((a) => a.trim().isNotEmpty))
            Text('•  ${a.trim()}', style: st(13)),
        ],
        if (!sidebarMode &&
            r.languages.any((l) => l.name.trim().isNotEmpty)) ...[
          heading(t('languages')),
          Text(_languagesText(r, lang), style: st(13, height: 1.55)),
        ],
      ];
    }

    Widget header({required bool filled}) {
      final align = tpl.centeredName
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start;
      final nameColor = filled ? Colors.white : Brand.ink;
      final subColor = filled ? Colors.white : tpl.accent;
      final contactColor =
          filled ? Colors.white : const Color(0xFF5B6B78);
      final showPhoto = r.showPhoto &&
          r.photoBase64.isNotEmpty &&
          tpl.photo != PhotoStyle.none;
      final inner = Column(
        crossAxisAlignment: align,
        children: [
          if (showPhoto) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(
                  tpl.photo == PhotoStyle.circle ? 99 : 14),
              child: Image.memory(base64Decode(r.photoBase64),
                  width: 84, height: 84, fit: BoxFit.cover),
            ),
            const SizedBox(height: 10),
          ],
          Text(r.name.isEmpty ? t('yourName') : r.name,
              textAlign: tpl.centeredName ? TextAlign.center : null,
              style: st(27, bold: true, color: nameColor, height: 1.12)),
          if (r.jobTitle.trim().isNotEmpty)
            Text(r.jobTitle,
                style: st(16, bold: true, color: subColor, height: 1.25)),
          if (contact.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(contact,
                  textAlign: tpl.centeredName ? TextAlign.center : null,
                  style: st(11.5, color: contactColor, height: 1.35)),
            ),
        ],
      );
      if (filled) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(18 * d),
          decoration: BoxDecoration(
            color: tpl.sidebar,
            borderRadius: BorderRadius.circular(10),
          ),
          child: inner,
        );
      }
      return Column(
        crossAxisAlignment: align,
        children: [
          inner,
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Container(height: 2.4, color: tpl.accent),
          ),
        ],
      );
    }

    Widget sidebarBlock() {
      TextStyle sst(double size, {bool bold = false}) => TextStyle(
            fontFamily: font,
            fontSize: size * d,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
            color: Colors.white,
            height: 1.45,
          );
      Widget sheading(String text) => Padding(
            padding: EdgeInsets.only(top: 16 * d, bottom: 6 * d),
            child: Text(
              tpl.uppercaseHeadings && lang != 'ar'
                  ? text.toUpperCase()
                  : text,
              style: sst(12.5, bold: true),
            ),
          );
      return Container(
        color: tpl.sidebar,
        padding: EdgeInsets.all(16 * d),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (r.showPhoto &&
                r.photoBase64.isNotEmpty &&
                tpl.photo != PhotoStyle.none) ...[
              ClipOval(
                child: Image.memory(base64Decode(r.photoBase64),
                    width: 92, height: 92, fit: BoxFit.cover),
              ),
              const SizedBox(height: 12),
            ],
            Text(r.name.isEmpty ? t('yourName') : r.name,
                style: sst(22, bold: true)),
            if (r.jobTitle.trim().isNotEmpty)
              Text(r.jobTitle, style: sst(14, bold: true)),
            if (contact.isNotEmpty) ...[
              sheading(t('contact')),
              Text(contact.replaceAll('  |  ', '\n'), style: sst(11.5)),
            ],
            if (r.skills.isNotEmpty) ...[
              sheading(t('skills')),
              for (final s in r.skills)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('•  $s', style: sst(12.5)),
                ),
            ],
            if (r.languages.any((l) => l.name.trim().isNotEmpty)) ...[
              sheading(t('languages')),
              Text(_languagesText(r, lang).replaceAll('  •  ', '\n'),
                  style: sst(12.5)),
            ],
          ],
        ),
      );
    }

    final isSidebar = tpl.layout == TemplateLayout.sidebarStart ||
        tpl.layout == TemplateLayout.sidebarEnd;
    final Widget body;
    if (isSidebar) {
      final side = Expanded(flex: 4, child: sidebarBlock());
      final main = Expanded(
        flex: 7,
        child: Padding(
          padding: EdgeInsets.all(18 * d),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: mainSections(sidebarMode: true),
          ),
        ),
      );
      body = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: tpl.layout == TemplateLayout.sidebarStart
              ? [side, main]
              : [main, side],
        ),
      );
    } else {
      body = Padding(
        padding: EdgeInsets.all((tpl.layout == TemplateLayout.spacious
                ? 26
                : tpl.layout == TemplateLayout.compact
                    ? 15
                    : 20) *
            d),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header(filled: tpl.layout == TemplateLayout.headerBand),
            ...mainSections(sidebarMode: false),
          ],
        ),
      );
    }

    final card = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: body,
    );

    if (!compact) return card;
    // Live thumbnail: render at full width, scale down, clip height.
    return SizedBox(
      height: 210,
      child: ClipRect(
        child: FittedBox(
          fit: BoxFit.fitWidth,
          alignment: Alignment.topCenter,
          child: SizedBox(width: 360, child: card),
        ),
      ),
    );
  }

  Widget _jobBlock(
    JobEntry j,
    String Function(String) t,
    TextStyle Function(double, {bool bold, Color? color, double height}) st,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          [
            j.title.trim(),
            if (j.company.trim().isNotEmpty) j.company.trim(),
          ].join(' - '),
          style: st(14.5, bold: true),
        ),
        if (j.fromYear.trim().isNotEmpty)
          Text(
            '${j.fromYear.trim()} - ${j.toYear.trim().isEmpty ? t('present') : j.toYear.trim()}',
            style: st(11.5, color: const Color(0xFF5B6B78)),
          ),
        for (final b in j.effectiveBullets)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text('•  $b', style: st(13)),
          ),
      ],
    );
  }
}

String _languagesText(Resume r, String lang) => r.languages
    .where((l) => l.name.trim().isNotEmpty)
    .map((l) =>
        '${l.name.trim()} (${Strings.of(lang, const ['levelBasic', 'levelGood', 'levelFluent', 'levelNative'][l.level.clamp(0, 3)])})')
    .join('  •  ');

/// A rich sample resume for onboarding / empty state: shows the end
/// result with bullets, numbers, projects and certifications.
Resume sampleResume(String lang) {
  final ar = lang == 'ar';
  final cat = categoryById('sales');
  return Resume(
    id: 'sample',
    name: ar ? 'سارة أحمد' : 'Sara Ahmad',
    jobTitle: ar ? 'مساعدة مبيعات' : 'Sales Assistant',
    categoryId: 'sales',
    email: 'sara@mail.com',
    phone: '+90 555 123 4567',
    city: ar ? 'إسطنبول' : 'Istanbul',
    summary: cat.summaries(lang).first,
    jobs: [
      JobEntry(
        title: ar ? 'مساعدة مبيعات' : 'Sales Assistant',
        company: ar ? 'محل النور' : 'Al Noor Store',
        fromYear: '2022',
        toYear: '',
        bullets: cat.bullets(lang).take(4).toList(),
      ),
      JobEntry(
        title: ar ? 'أمينة صندوق' : 'Cashier',
        company: ar ? 'سوبر ماركت الأمل' : 'Al Amal Market',
        fromYear: '2020',
        toYear: '2022',
        bullets: cat.bullets(lang).skip(4).take(3).toList(),
      ),
    ],
    education: [
      EduEntry(
          school: ar ? 'ثانوية الأمل' : 'Al Amal High School',
          degree: ar ? 'شهادة ثانوية' : 'High School Diploma',
          year: '2021'),
    ],
    skills: cat.skills(lang).take(10).toList(),
    languages: [
      LangEntry(name: ar ? 'العربية' : 'Arabic', level: 3),
      LangEntry(name: ar ? 'الإنجليزية' : 'English', level: 1),
    ],
    certifications: [
      ar ? 'شهادة خدمة الزبائن 2023' : 'Customer Service Certificate 2023',
    ],
    templateId: 'modern',
  );
}
