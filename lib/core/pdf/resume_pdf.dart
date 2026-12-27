import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/strings.dart';
import '../model/resume.dart';

/// Builds the resume PDF. Clean text only (no tables, no images), so ATS
/// robots can read every word. The four looks change color and header
/// style only; the words stay exactly what the user wrote.
Future<Uint8List> buildResumePdf(Resume r, {required String lang}) async {
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/almarai/Almarai-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/almarai/Almarai-ExtraBold.ttf'),
  );
  final rtl = lang == 'ar';
  String t(String key) => Strings.of(lang, key);

  final accent = switch (r.template) {
    ResumeTemplate.basic => PdfColor.fromHex('#0B5563'),
    ResumeTemplate.modern => PdfColor.fromHex('#5B21B6'),
    ResumeTemplate.bold => PdfColor.fromHex('#EA580C'),
    ResumeTemplate.elegant => PdfColor.fromHex('#7C5C2E'),
  };
  final dark = PdfColor.fromHex('#14232E');
  final grey = PdfColor.fromHex('#5B6B78');

  pw.TextStyle style(double size,
          {bool isBold = false, PdfColor? color, double height = 1.35}) =>
      pw.TextStyle(
        font: isBold ? bold : regular,
        fontSize: size,
        color: color ?? dark,
        height: height,
      );

  pw.Widget heading(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 18, bottom: 6),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(text.toUpperCase(),
                style: style(13, isBold: true, color: accent)),
            pw.SizedBox(height: 3),
            pw.Container(height: 1.6, color: accent),
          ],
        ),
      );

  final contact = [
    if (r.email.trim().isNotEmpty) r.email.trim(),
    if (r.phone.trim().isNotEmpty) r.phone.trim(),
    if (r.city.trim().isNotEmpty) r.city.trim(),
  ].join('  |  ');

  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(42, 40, 42, 40),
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      build: (context) => [
        if (r.template == ResumeTemplate.bold ||
            r.template == ResumeTemplate.modern)
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(r.name,
                    style: style(26,
                        isBold: true, color: PdfColors.white, height: 1.1)),
                if (r.jobTitle.trim().isNotEmpty)
                  pw.Text(r.jobTitle,
                      style: style(15, color: PdfColors.white)),
                if (contact.isNotEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 6),
                    child: pw.Text(contact,
                        style: style(11, color: PdfColors.white)),
                  ),
              ],
            ),
          )
        else ...[
          pw.Text(r.name, style: style(28, isBold: true, height: 1.1)),
          if (r.jobTitle.trim().isNotEmpty)
            pw.Text(r.jobTitle,
                style: style(16, isBold: true, color: accent)),
          if (contact.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 5),
              child: pw.Text(contact, style: style(11.5, color: grey)),
            ),
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 10),
            child: pw.Container(height: 2.4, color: accent),
          ),
        ],
        if (r.summary.trim().isNotEmpty) ...[
          heading(t('summary')),
          pw.Text(r.summary.trim(), style: style(12.5)),
        ],
        if (r.jobs.any((j) => j.title.trim().isNotEmpty)) ...[
          heading(t('experience')),
          for (final j in r.jobs.where((j) => j.title.trim().isNotEmpty))
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    [
                      j.title.trim(),
                      if (j.company.trim().isNotEmpty) j.company.trim(),
                    ].join(' - '),
                    style: style(13.5, isBold: true),
                  ),
                  if (j.fromYear.trim().isNotEmpty)
                    pw.Text(
                      '${j.fromYear.trim()} - ${j.toYear.trim().isEmpty ? t('present') : j.toYear.trim()}',
                      style: style(11, color: grey),
                    ),
                  if (j.details.trim().isNotEmpty)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 3),
                      child: pw.Text(j.details.trim(), style: style(12.5)),
                    ),
                ],
              ),
            ),
        ],
        if (r.education
            .any((e) => e.school.trim().isNotEmpty || e.degree.trim().isNotEmpty)) ...[
          heading(t('education')),
          for (final e in r.education
              .where((e) => e.school.trim().isNotEmpty || e.degree.trim().isNotEmpty))
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 7),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    [
                      if (e.degree.trim().isNotEmpty) e.degree.trim(),
                      if (e.school.trim().isNotEmpty) e.school.trim(),
                    ].join(' - '),
                    style: style(13, isBold: true),
                  ),
                  if (e.year.trim().isNotEmpty)
                    pw.Text(e.year.trim(), style: style(11, color: grey)),
                ],
              ),
            ),
        ],
        if (r.skills.isNotEmpty) ...[
          heading(t('skills')),
          pw.Text(r.skills.join('  •  '), style: style(12.5)),
        ],
        if (r.languages.any((l) => l.name.trim().isNotEmpty)) ...[
          heading(t('languages')),
          pw.Text(
            r.languages
                .where((l) => l.name.trim().isNotEmpty)
                .map((l) =>
                    '${l.name.trim()} (${Strings.of(lang, const ['levelBasic', 'levelGood', 'levelFluent', 'levelNative'][l.level.clamp(0, 3)])})')
                .join('  •  '),
            style: style(12.5),
          ),
        ],
      ],
    ),
  );
  return doc.save();
}
