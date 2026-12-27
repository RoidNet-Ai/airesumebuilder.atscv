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

  static Color templateAccent(ResumeTemplate t) => switch (t) {
        ResumeTemplate.basic => const Color(0xFF0B5563),
        ResumeTemplate.modern => violet,
        ResumeTemplate.bold => const Color(0xFFEA580C),
        ResumeTemplate.elegant => const Color(0xFF7C5C2E),
      };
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

/// Live resume preview. Mirrors the PDF look for the chosen template.
class ResumePreview extends StatelessWidget {
  const ResumePreview({super.key, required this.resume, required this.lang});

  final Resume resume;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final r = resume;
    final accent = Brand.templateAccent(r.template);
    String t(String k) => Strings.of(lang, k);
    final contact = [
      if (r.email.trim().isNotEmpty) r.email.trim(),
      if (r.phone.trim().isNotEmpty) r.phone.trim(),
      if (r.city.trim().isNotEmpty) r.city.trim(),
    ].join('  |  ');
    final filledHeader = r.template == ResumeTemplate.bold ||
        r.template == ResumeTemplate.modern;

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text.toUpperCase(),
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: 0.6)),
              const SizedBox(height: 3),
              Container(height: 1.6, color: accent),
            ],
          ),
        );

    return Container(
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (filledHeader)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.name.isEmpty ? 'Your Name' : r.name,
                      style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.1)),
                  if (r.jobTitle.trim().isNotEmpty)
                    Text(r.jobTitle,
                        style: const TextStyle(
                            fontSize: 15, color: Colors.white)),
                  if (contact.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(contact,
                          style: const TextStyle(
                              fontSize: 11.5, color: Colors.white)),
                    ),
                ],
              ),
            )
          else ...[
            Text(r.name.isEmpty ? 'Your Name' : r.name,
                style: const TextStyle(
                    fontSize: 27, fontWeight: FontWeight.w800, height: 1.1)),
            if (r.jobTitle.trim().isNotEmpty)
              Text(r.jobTitle,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: accent)),
            if (contact.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(contact,
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFF5B6B78))),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Container(height: 2.4, color: accent),
            ),
          ],
          if (r.summary.trim().isNotEmpty) ...[
            heading(t('summary')),
            Text(r.summary.trim(),
                style: const TextStyle(fontSize: 13.5, height: 1.45)),
          ],
          if (r.jobs.any((j) => j.title.trim().isNotEmpty)) ...[
            heading(t('experience')),
            for (final j in r.jobs.where((j) => j.title.trim().isNotEmpty))
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        j.title.trim(),
                        if (j.company.trim().isNotEmpty) j.company.trim(),
                      ].join(' - '),
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w800),
                    ),
                    if (j.fromYear.trim().isNotEmpty)
                      Text(
                        '${j.fromYear.trim()} - ${j.toYear.trim().isEmpty ? t('present') : j.toYear.trim()}',
                        style: const TextStyle(
                            fontSize: 11.5, color: Color(0xFF5B6B78)),
                      ),
                    if (j.details.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(j.details.trim(),
                            style:
                                const TextStyle(fontSize: 13, height: 1.45)),
                      ),
                  ],
                ),
              ),
          ],
          if (r.education.any(
              (e) => e.school.trim().isNotEmpty || e.degree.trim().isNotEmpty)) ...[
            heading(t('education')),
            for (final e in r.education.where((e) =>
                e.school.trim().isNotEmpty || e.degree.trim().isNotEmpty))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        if (e.degree.trim().isNotEmpty) e.degree.trim(),
                        if (e.school.trim().isNotEmpty) e.school.trim(),
                      ].join(' - '),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    if (e.year.trim().isNotEmpty)
                      Text(e.year.trim(),
                          style: const TextStyle(
                              fontSize: 11.5, color: Color(0xFF5B6B78))),
                  ],
                ),
              ),
          ],
          if (r.skills.isNotEmpty) ...[
            heading(t('skills')),
            Text(r.skills.join('  •  '),
                style: const TextStyle(fontSize: 13, height: 1.5)),
          ],
          if (r.languages.any((l) => l.name.trim().isNotEmpty)) ...[
            heading(t('languages')),
            Text(
              r.languages
                  .where((l) => l.name.trim().isNotEmpty)
                  .map((l) =>
                      '${l.name.trim()} (${Strings.of(lang, const ['levelBasic', 'levelGood', 'levelFluent', 'levelNative'][l.level.clamp(0, 3)])})')
                  .join('  •  '),
              style: const TextStyle(fontSize: 13, height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}

/// A sample resume for onboarding / empty state (shows the end result).
Resume sampleResume(String lang) {
  final ar = lang == 'ar';
  return Resume(
    id: 'sample',
    name: ar ? 'سارة أحمد' : 'Sara Ahmad',
    jobTitle: ar ? 'مساعدة مبيعات' : 'Sales Assistant',
    categoryId: 'sales',
    email: 'sara@mail.com',
    phone: '+90 555 123 4567',
    city: ar ? 'إسطنبول' : 'Istanbul',
    summary: categoryById('sales').summaries(lang).first,
    jobs: [
      JobEntry(
        title: ar ? 'مساعدة مبيعات' : 'Sales Assistant',
        company: ar ? 'محل النور' : 'Al Noor Store',
        fromYear: '2022',
        toYear: '',
        details: categoryById('sales').bullets(lang).take(2).join(' '),
      ),
    ],
    education: [
      EduEntry(
          school: ar ? 'ثانوية الأمل' : 'Al Amal High School',
          degree: ar ? 'شهادة ثانوية' : 'High School Diploma',
          year: '2021'),
    ],
    skills: categoryById('sales').skills(lang).take(6).toList(),
    languages: [
      LangEntry(name: ar ? 'العربية' : 'Arabic', level: 3),
      LangEntry(name: ar ? 'الإنجليزية' : 'English', level: 1),
    ],
    template: ResumeTemplate.modern,
  );
}
