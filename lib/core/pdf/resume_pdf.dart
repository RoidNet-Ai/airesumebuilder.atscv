import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/strings.dart';
import '../model/resume.dart';

/// Font files per resume family (old repo fonts). Arabic maps to a
/// family with Arabic glyphs via ResumeTemplateDef.fontFor.
const Map<String, (String, String)> _fontFiles = {
  'Almarai': (
    'assets/fonts/almarai/Almarai-Regular.ttf',
    'assets/fonts/almarai/Almarai-ExtraBold.ttf'
  ),
  'Tajawal': (
    'assets/fonts/resume/Tajawal-Regular.ttf',
    'assets/fonts/resume/Tajawal-Bold.ttf'
  ),
  'Amiri': (
    'assets/fonts/resume/Amiri-Regular.ttf',
    'assets/fonts/resume/Amiri-Bold.ttf'
  ),
  'Inter': (
    'assets/fonts/resume/Inter-Regular.ttf',
    'assets/fonts/resume/Inter-Bold.ttf'
  ),
  'Roboto': (
    'assets/fonts/resume/Roboto-Regular.ttf',
    'assets/fonts/resume/Roboto-Bold.ttf'
  ),
  'Arial': (
    'assets/fonts/resume/Arial-Regular.ttf',
    'assets/fonts/resume/Arial-Bold.ttf'
  ),
  'Times': (
    'assets/fonts/resume/Times-Regular.ttf',
    'assets/fonts/resume/Times-Bold.ttf'
  ),
};

PdfColor _c(String hex) => PdfColor.fromHex(hex);
String _hex(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Builds the resume PDF matching the chosen template: same layout
/// family, colors, font and sections as the live preview. Always
/// real selectable text (never an image of text), correct RTL for
/// Arabic, clean page breaks via MultiPage (sections keep together
/// where they fit; a near-empty page 2 is avoided by density).
Future<Uint8List> buildResumePdf(Resume r, {required String lang}) async {
  final tpl = r.template;
  final family = tpl.fontFor(lang);
  final files = _fontFiles[family] ?? _fontFiles['Almarai']!;
  final regular = pw.Font.ttf(await rootBundle.load(files.$1));
  final bold = pw.Font.ttf(await rootBundle.load(files.$2));
  final rtl = lang == 'ar';
  String t(String key) => Strings.of(lang, key);
  final d = tpl.density;
  final accent = _c(_hex(tpl.accent.toARGB32()));
  final accent2 = _c(_hex(tpl.accent2.toARGB32()));
  final sidebarColor = _c(_hex(tpl.sidebar.toARGB32()));
  final dark = _c('#14232E');
  final grey = _c('#5B6B78');

  pw.TextStyle style(double size,
          {bool isBold = false, PdfColor? color, double height = 1.4}) =>
      pw.TextStyle(
        font: isBold ? bold : regular,
        fontSize: size * d,
        color: color ?? dark,
        height: height,
      );

  pw.Widget heading(String text) {
    final label =
        tpl.uppercaseHeadings && !rtl ? text.toUpperCase() : text;
    final title = pw.Text(label,
        style: style(12.5, isBold: true, color: accent, height: 1.2));
    final inner = switch (tpl.heading) {
      HeadingStyle.underline => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            title,
            pw.SizedBox(height: 3),
            pw.Container(height: 1.4, color: accent),
          ],
        ),
      HeadingStyle.bar => pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          color: PdfColor(accent.red, accent.green, accent.blue, 0.12),
          child: title,
        ),
      HeadingStyle.pill => pw.Align(
          alignment: rtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
          child: pw.Container(
            padding:
                const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(99),
            ),
            child: pw.Text(label,
                style: style(11.5,
                    isBold: true, color: PdfColors.white, height: 1.2)),
          ),
        ),
      HeadingStyle.plain => title,
      HeadingStyle.sideRule => pw.Row(
          children: [
            pw.Container(width: 4, height: 17 * d, color: accent2),
            pw.SizedBox(width: 8),
            title,
          ],
        ),
    };
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: 15 * d, bottom: 6 * d),
      child: inner,
    );
  }

  final contactParts = [
    if (r.email.trim().isNotEmpty) r.email.trim(),
    if (r.phone.trim().isNotEmpty) r.phone.trim(),
    if (r.city.trim().isNotEmpty) r.city.trim(),
    if (r.linkedin.trim().isNotEmpty) r.linkedin.trim(),
    if (r.website.trim().isNotEmpty) r.website.trim(),
  ];
  final contact = contactParts.join('  |  ');
  final photoBytes = (r.showPhoto &&
          r.photoBase64.isNotEmpty &&
          tpl.photo != PhotoStyle.none)
      ? base64Decode(r.photoBase64)
      : null;

  pw.Widget jobBlock(JobEntry j) {
    final content = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          [j.title.trim(), if (j.company.trim().isNotEmpty) j.company.trim()]
              .join(' - '),
          style: style(13.5, isBold: true, height: 1.25),
        ),
        if (j.fromYear.trim().isNotEmpty)
          pw.Text(
            '${j.fromYear.trim()} - ${j.toYear.trim().isEmpty ? t('present') : j.toYear.trim()}',
            style: style(11, color: grey, height: 1.25),
          ),
        for (final b in j.effectiveBullets)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text('•  $b', style: style(12.5)),
          ),
      ],
    );
    if (tpl.layout != TemplateLayout.timeline) return content;
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          children: [
            pw.Container(
              width: 10,
              height: 10,
              decoration:
                  pw.BoxDecoration(color: accent2, shape: pw.BoxShape.circle),
            ),
            pw.Container(
              width: 2,
              height: 52 * d,
              color: PdfColor(accent.red, accent.green, accent.blue, 0.35),
            ),
          ],
        ),
        pw.SizedBox(width: 10),
        pw.Expanded(child: content),
      ],
    );
  }

  pw.Widget skillsWidget() => switch (tpl.skills) {
        SkillStyle.text =>
          pw.Text(r.skills.join('  •  '), style: style(12.5, height: 1.55)),
        SkillStyle.chips => pw.Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in r.skills)
                pw.Container(
                  padding:
                      const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: pw.BoxDecoration(
                    color: PdfColor(accent.red, accent.green, accent.blue, 0.10),
                    borderRadius: pw.BorderRadius.circular(99),
                    border: pw.Border.all(
                        color: PdfColor(
                            accent.red, accent.green, accent.blue, 0.35)),
                  ),
                  child: pw.Text(s, style: style(11.5, height: 1.2)),
                ),
            ],
          ),
        SkillStyle.twoColumn => pw.Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              for (final s in r.skills)
                pw.SizedBox(
                  width: 215,
                  child: pw.Text('•  $s', style: style(12.5, height: 1.4)),
                ),
            ],
          ),
      };

  String languagesText() => r.languages
      .where((l) => l.name.trim().isNotEmpty)
      .map((l) =>
          '${l.name.trim()} (${Strings.of(lang, const ['levelBasic', 'levelGood', 'levelFluent', 'levelNative'][l.level.clamp(0, 3)])})')
      .join('  •  ');

  List<pw.Widget> mainSections({required bool sidebarMode}) {
    final jobs = r.jobs.where((j) => j.title.trim().isNotEmpty).toList();
    final edu = r.education
        .where((e) => e.school.trim().isNotEmpty || e.degree.trim().isNotEmpty)
        .toList();
    return [
      if (r.summary.trim().isNotEmpty) ...[
        heading(t('summary')),
        pw.Text(r.summary.trim(), style: style(12.5)),
      ],
      if (jobs.isNotEmpty) ...[
        heading(t('experience')),
        for (final j in jobs)
          pw.Padding(
            padding: pw.EdgeInsets.only(bottom: 10 * d),
            child: jobBlock(j),
          ),
      ],
      if (r.projects.any((p) => p.title.trim().isNotEmpty)) ...[
        heading(t('projects')),
        for (final p in r.projects.where((p) => p.title.trim().isNotEmpty))
          pw.Padding(
            padding: pw.EdgeInsets.only(bottom: 8 * d),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(p.title.trim(), style: style(13.5, isBold: true)),
                if (p.details.trim().isNotEmpty)
                  pw.Text(p.details.trim(), style: style(12.5)),
                if (p.link.trim().isNotEmpty)
                  pw.Text(p.link.trim(), style: style(11.5, color: accent)),
              ],
            ),
          ),
      ],
      if (edu.isNotEmpty) ...[
        heading(t('education')),
        for (final e in edu)
          pw.Padding(
            padding: pw.EdgeInsets.only(bottom: 6 * d),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  [
                    if (e.degree.trim().isNotEmpty) e.degree.trim(),
                    if (e.school.trim().isNotEmpty) e.school.trim(),
                  ].join(' - '),
                  style: style(13.5, isBold: true, height: 1.25),
                ),
                if (e.year.trim().isNotEmpty)
                  pw.Text(e.year.trim(), style: style(11, color: grey)),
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
          pw.Text('•  ${c.trim()}', style: style(12.5)),
      ],
      if (r.achievements.any((a) => a.trim().isNotEmpty)) ...[
        heading(t('achievements')),
        for (final a in r.achievements.where((a) => a.trim().isNotEmpty))
          pw.Text('•  ${a.trim()}', style: style(12.5)),
      ],
      if (!sidebarMode && r.languages.any((l) => l.name.trim().isNotEmpty)) ...[
        heading(t('languages')),
        pw.Text(languagesText(), style: style(12.5, height: 1.55)),
      ],
    ];
  }

  pw.Widget header({required bool filled}) {
    final align = tpl.centeredName
        ? pw.CrossAxisAlignment.center
        : pw.CrossAxisAlignment.start;
    final inner = pw.Column(
      crossAxisAlignment: align,
      children: [
        if (photoBytes != null) ...[
          pw.ClipRRect(
            horizontalRadius: tpl.photo == PhotoStyle.circle ? 99 : 12,
            verticalRadius: tpl.photo == PhotoStyle.circle ? 99 : 12,
            child: pw.Image(pw.MemoryImage(photoBytes),
                width: 78, height: 78, fit: pw.BoxFit.cover),
          ),
          pw.SizedBox(height: 10),
        ],
        pw.Text(r.name.isEmpty ? t('yourName') : r.name,
            textAlign: tpl.centeredName ? pw.TextAlign.center : null,
            style: style(26,
                isBold: true,
                color: filled ? PdfColors.white : dark,
                height: 1.12)),
        if (r.jobTitle.trim().isNotEmpty)
          pw.Text(r.jobTitle,
              style: style(15.5,
                  isBold: true,
                  color: filled ? PdfColors.white : accent,
                  height: 1.25)),
        if (contact.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 5),
            child: pw.Text(contact,
                textAlign: tpl.centeredName ? pw.TextAlign.center : null,
                style: style(11,
                    color: filled ? PdfColors.white : grey, height: 1.35)),
          ),
      ],
    );
    if (filled) {
      return pw.Container(
        width: double.infinity,
        padding: pw.EdgeInsets.all(18 * d),
        decoration: pw.BoxDecoration(
          color: sidebarColor,
          borderRadius: pw.BorderRadius.circular(10),
        ),
        child: inner,
      );
    }
    return pw.Column(
      crossAxisAlignment: align,
      children: [
        inner,
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 9),
          child: pw.Container(height: 2.4, color: accent),
        ),
      ],
    );
  }

  final doc = pw.Document(
    title: '${r.displayTitle} - CV',
    author: r.name,
  );
  final isSidebar = tpl.layout == TemplateLayout.sidebarStart ||
      tpl.layout == TemplateLayout.sidebarEnd;

  if (isSidebar) {
    pw.TextStyle sst(double size, {bool isBold = false}) => pw.TextStyle(
          font: isBold ? bold : regular,
          fontSize: size * d,
          color: PdfColors.white,
          height: 1.45,
        );
    pw.Widget sheading(String text) => pw.Padding(
          padding: pw.EdgeInsets.only(top: 16 * d, bottom: 6 * d),
          child: pw.Text(
            tpl.uppercaseHeadings && !rtl ? text.toUpperCase() : text,
            style: sst(12, isBold: true),
          ),
        );
    final sidebarChildren = <pw.Widget>[
      if (photoBytes != null) ...[
        pw.ClipOval(
          child: pw.Image(pw.MemoryImage(photoBytes),
              width: 86, height: 86, fit: pw.BoxFit.cover),
        ),
        pw.SizedBox(height: 12),
      ],
      pw.Text(r.name.isEmpty ? t('yourName') : r.name,
          style: sst(21, isBold: true)),
      if (r.jobTitle.trim().isNotEmpty)
        pw.Text(r.jobTitle, style: sst(13.5, isBold: true)),
      if (contactParts.isNotEmpty) ...[
        sheading(t('contact')),
        for (final c in contactParts)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.Text(c, style: sst(11)),
          ),
      ],
      if (r.skills.isNotEmpty) ...[
        sheading(t('skills')),
        for (final s in r.skills)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.Text('•  $s', style: sst(12)),
          ),
      ],
      if (r.languages.any((l) => l.name.trim().isNotEmpty)) ...[
        sheading(t('languages')),
        pw.Text(languagesText().replaceAll('  •  ', '\n'), style: sst(12)),
      ],
    ];
    // Partition splits both columns across pages cleanly; sidebar
    // background is painted per page behind its column.
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (context) => [
          pw.Partition(
            children: [
              if (tpl.layout == TemplateLayout.sidebarStart)
                pw.PartitionColumn(
                  width: 178,
                  child: pw.Container(
                    color: sidebarColor,
                    padding: pw.EdgeInsets.fromLTRB(18, 36, 16, 36),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: sidebarChildren,
                    ),
                  ),
                ),
              pw.PartitionColumn(
                child: pw.Padding(
                  padding: const pw.EdgeInsets.fromLTRB(22, 28, 36, 36),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: mainSections(sidebarMode: true),
                  ),
                ),
              ),
              if (tpl.layout == TemplateLayout.sidebarEnd)
                pw.PartitionColumn(
                  width: 178,
                  child: pw.Container(
                    color: sidebarColor,
                    padding: pw.EdgeInsets.fromLTRB(16, 36, 18, 36),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: sidebarChildren,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  } else {
    final margin = switch (tpl.layout) {
      TemplateLayout.spacious => 52.0,
      TemplateLayout.compact => 34.0,
      _ => 42.0,
    };
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.fromLTRB(margin, 38, margin, 38),
        textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (context) => [
          header(filled: tpl.layout == TemplateLayout.headerBand),
          ...mainSections(sidebarMode: false),
        ],
      ),
    );
  }
  return doc.save();
}

/// Cover letter PDF (simple, clean, same font as the resume).
Future<Uint8List> buildCoverLetterPdf(Resume r, {required String lang}) async {
  final family = r.template.fontFor(lang);
  final files = _fontFiles[family] ?? _fontFiles['Almarai']!;
  final regular = pw.Font.ttf(await rootBundle.load(files.$1));
  final bold = pw.Font.ttf(await rootBundle.load(files.$2));
  final rtl = lang == 'ar';
  final accent = _c(_hex(r.template.accent.toARGB32()));
  final contact = [
    if (r.email.trim().isNotEmpty) r.email.trim(),
    if (r.phone.trim().isNotEmpty) r.phone.trim(),
    if (r.city.trim().isNotEmpty) r.city.trim(),
  ].join('  |  ');
  final doc = pw.Document(title: '${r.displayTitle} - Cover Letter');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(48, 44, 48, 44),
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      build: (context) => [
        pw.Text(r.name,
            style: pw.TextStyle(font: bold, fontSize: 22, height: 1.15)),
        if (r.jobTitle.trim().isNotEmpty)
          pw.Text(r.jobTitle,
              style: pw.TextStyle(font: bold, fontSize: 14, color: accent)),
        if (contact.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4),
            child: pw.Text(contact,
                style: pw.TextStyle(
                    font: regular, fontSize: 11, color: _c('#5B6B78'))),
          ),
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 10, bottom: 18),
          child: pw.Container(height: 2.2, color: accent),
        ),
        pw.Text(r.coverLetter.trim(),
            style: pw.TextStyle(font: regular, fontSize: 13, height: 1.65)),
      ],
    ),
  );
  return doc.save();
}
