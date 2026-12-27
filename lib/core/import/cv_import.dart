import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../model/resume.dart';

/// On-device CV file text extraction: TXT, DOCX (zip + XML) and
/// text-based PDF (FlateDecode streams + Tj/TJ text operators +
/// ToUnicode maps when present). Scanned/image CVs have no text
/// layer and return empty - the UI says so honestly (no fake OCR).
String extractCvText(Uint8List bytes, String fileName) {
  final lower = fileName.toLowerCase();
  try {
    if (lower.endsWith('.txt') || lower.endsWith('.md')) {
      return utf8.decode(bytes, allowMalformed: true);
    }
    if (lower.endsWith('.docx')) return _docxText(bytes);
    if (lower.endsWith('.pdf')) return _pdfText(bytes);
  } catch (_) {
    return '';
  }
  // Unknown extension: sniff magic bytes.
  if (bytes.length > 4 &&
      bytes[0] == 0x25 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x44 &&
      bytes[3] == 0x46) {
    try {
      return _pdfText(bytes);
    } catch (_) {
      return '';
    }
  }
  if (bytes.length > 2 && bytes[0] == 0x50 && bytes[1] == 0x4B) {
    try {
      return _docxText(bytes);
    } catch (_) {
      return '';
    }
  }
  return utf8.decode(bytes, allowMalformed: true);
}

String _docxText(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final out = StringBuffer();
  for (final file in archive.files) {
    if (file.name == 'word/document.xml' ||
        file.name.startsWith('word/header') ||
        file.name.startsWith('word/footer')) {
      var xml = utf8.decode(file.content as List<int>, allowMalformed: true);
      xml = xml
          .replaceAll(RegExp(r'</w:p>'), '\n')
          .replaceAll(RegExp(r'<w:tab[^>]*/>'), ' ')
          .replaceAll(RegExp(r'<[^>]+>'), '');
      out.writeln(_unescapeXml(xml));
    }
  }
  return out.toString();
}

String _unescapeXml(String s) => s
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'");

/// Minimal but real PDF text extraction. Handles FlateDecode content
/// streams, literal strings with escapes, hex strings, TJ kerning
/// arrays, line moves (Td/TD/T*), and ToUnicode CMaps (bfchar /
/// bfrange) so subset-font PDFs (including our own exports) map
/// glyph codes back to real characters where the file provides it.
String _pdfText(Uint8List bytes) {
  final raw = latin1.decode(bytes, allowInvalid: true);
  final cmap = <int, String>{};
  final streams = <String>[];

  var index = 0;
  while (true) {
    final start = raw.indexOf('stream', index);
    if (start < 0) break;
    var dataStart = start + 6;
    if (dataStart < raw.length && raw[dataStart] == '\r') dataStart++;
    if (dataStart < raw.length && raw[dataStart] == '\n') dataStart++;
    final end = raw.indexOf('endstream', dataStart);
    if (end < 0) break;
    var dataEnd = end;
    while (dataEnd > dataStart &&
        (raw[dataEnd - 1] == '\n' || raw[dataEnd - 1] == '\r')) {
      dataEnd--;
    }
    final chunk = bytes.sublist(dataStart, dataEnd);
    String? decoded;
    try {
      decoded = latin1.decode(ZLibDecoder().convert(chunk));
    } catch (_) {
      try {
        decoded = latin1.decode(chunk);
      } catch (_) {
        decoded = null;
      }
    }
    if (decoded != null) {
      if (decoded.contains('beginbfchar') ||
          decoded.contains('beginbfrange')) {
        _parseCmap(decoded, cmap);
      } else if (decoded.contains('BT') &&
          (decoded.contains('Tj') || decoded.contains('TJ'))) {
        streams.add(decoded);
      }
    }
    index = end + 9;
  }

  final out = StringBuffer();
  for (final content in streams) {
    out.writeln(_contentText(content, cmap));
  }
  return out
      .toString()
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

void _parseCmap(String text, Map<int, String> cmap) {
  final bfchar = RegExp(r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>');
  for (final m in bfchar.allMatches(text)) {
    final code = int.tryParse(m.group(1)!, radix: 16);
    if (code == null) continue;
    cmap[code] = _hexToUnicode(m.group(2)!);
  }
  final bfrange =
      RegExp(r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>');
  for (final m in bfrange.allMatches(text)) {
    final from = int.tryParse(m.group(1)!, radix: 16);
    final to = int.tryParse(m.group(2)!, radix: 16);
    final base = int.tryParse(m.group(3)!, radix: 16);
    if (from == null || to == null || base == null) continue;
    if (to - from > 512) continue;
    for (var c = from; c <= to; c++) {
      cmap[c] = String.fromCharCode(base + (c - from));
    }
  }
}

String _hexToUnicode(String hex) {
  final units = <int>[];
  for (var i = 0; i + 4 <= hex.length; i += 4) {
    units.add(int.parse(hex.substring(i, i + 4), radix: 16));
  }
  if (units.isEmpty && hex.length >= 2) {
    return String.fromCharCode(int.parse(hex, radix: 16));
  }
  return String.fromCharCodes(units);
}

String _decodePdfString(String s, Map<int, String> cmap) {
  // UTF-16BE with BOM.
  if (s.length >= 2 && s.codeUnitAt(0) == 0xFE && s.codeUnitAt(1) == 0xFF) {
    final units = <int>[];
    for (var i = 2; i + 1 < s.length; i += 2) {
      units.add((s.codeUnitAt(i) << 8) | s.codeUnitAt(i + 1));
    }
    return String.fromCharCodes(units);
  }
  if (cmap.isEmpty) return s;
  // Subset fonts: 2-byte codes when the map uses them, else 1-byte.
  final twoByte = cmap.keys.any((k) => k > 255);
  final out = StringBuffer();
  if (twoByte && s.length.isEven) {
    for (var i = 0; i + 1 < s.length; i += 2) {
      final code = (s.codeUnitAt(i) << 8) | s.codeUnitAt(i + 1);
      out.write(cmap[code] ?? '');
    }
    final mapped = out.toString();
    if (mapped.trim().isNotEmpty) return mapped;
  }
  for (final unit in s.codeUnits) {
    out.write(cmap[unit] ?? String.fromCharCode(unit));
  }
  return out.toString();
}

String _contentText(String content, Map<int, String> cmap) {
  final out = StringBuffer();
  var i = 0;
  String? lastString;
  var inArray = false;
  final arrayParts = <String>[];

  String readLiteral(int start) {
    final buf = StringBuffer();
    var depth = 1;
    var j = start + 1;
    while (j < content.length && depth > 0) {
      final ch = content[j];
      if (ch == '\\' && j + 1 < content.length) {
        final next = content[j + 1];
        switch (next) {
          case 'n':
            buf.write('\n');
            j += 2;
          case 'r':
            buf.write('\r');
            j += 2;
          case 't':
            buf.write('\t');
            j += 2;
          case '(':
          case ')':
          case '\\':
            buf.write(next);
            j += 2;
          default:
            if (RegExp(r'[0-7]').hasMatch(next)) {
              var oct = next;
              var k = j + 2;
              while (k < content.length &&
                  oct.length < 3 &&
                  RegExp(r'[0-7]').hasMatch(content[k])) {
                oct += content[k];
                k++;
              }
              buf.writeCharCode(int.parse(oct, radix: 8));
              j = k;
            } else {
              buf.write(next);
              j += 2;
            }
        }
      } else if (ch == '(') {
        depth++;
        buf.write(ch);
        j++;
      } else if (ch == ')') {
        depth--;
        if (depth > 0) buf.write(ch);
        j++;
      } else {
        buf.write(ch);
        j++;
      }
    }
    i = j;
    return buf.toString();
  }

  while (i < content.length) {
    final ch = content[i];
    if (ch == '(') {
      final s = _decodePdfString(readLiteral(i), cmap);
      if (inArray) {
        arrayParts.add(s);
      } else {
        lastString = s;
      }
      continue;
    }
    if (ch == '<' && i + 1 < content.length && content[i + 1] != '<') {
      final end = content.indexOf('>', i);
      if (end > i) {
        final hex =
            content.substring(i + 1, end).replaceAll(RegExp(r'\s'), '');
        if (RegExp(r'^[0-9A-Fa-f]+$').hasMatch(hex) && hex.length.isEven) {
          final bytes = <int>[];
          for (var k = 0; k + 1 < hex.length; k += 2) {
            bytes.add(int.parse(hex.substring(k, k + 2), radix: 16));
          }
          final s = _decodePdfString(latin1.decode(bytes), cmap);
          if (inArray) {
            arrayParts.add(s);
          } else {
            lastString = s;
          }
        }
        i = end + 1;
        continue;
      }
    }
    if (ch == '[') {
      inArray = true;
      arrayParts.clear();
      i++;
      continue;
    }
    if (ch == ']') {
      inArray = false;
      lastString = arrayParts.join();
      i++;
      continue;
    }
    // Operators / words.
    final wordMatch =
        RegExp(r"^[A-Za-z'*]{1,3}\b").firstMatch(content.substring(i));
    if (wordMatch != null) {
      final op = wordMatch.group(0)!;
      if ((op == 'Tj' || op == "'" || op == '"') && lastString != null) {
        out.write(lastString);
        out.write('\n');
        lastString = null;
      } else if (op == 'TJ' && lastString != null) {
        out.write(lastString);
        out.write('\n');
        lastString = null;
      } else if (op == 'Td' || op == 'TD' || op == 'T*') {
        out.write('\n');
      }
      i += op.length;
      continue;
    }
    i++;
  }
  return out.toString();
}

/// Rule-based structuring (EN + AR headings, email/phone/date
/// patterns). Used when AI structuring is unavailable, and as the
/// honest baseline the AI result must beat. Never invents data:
/// fields it cannot find stay empty for the user to fill.
Resume parseCvText(String text, {required String id}) {
  final r = Resume(id: id);
  final lines = text
      .split('\n')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
  if (lines.isEmpty) return r;
  final whole = lines.join('\n');

  final email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+').firstMatch(whole);
  if (email != null) r.email = email.group(0)!;
  final phone =
      RegExp(r'(\+?\d[\d\s\-()]{7,}\d)').firstMatch(whole.replaceAll(r.email, ''));
  if (phone != null) {
    final digits = phone.group(0)!.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 8 && digits.length <= 15) {
      r.phone = phone.group(0)!.trim();
    }
  }
  final link = RegExp(r'(linkedin\.com/\S+|https?://\S+)').firstMatch(whole);
  if (link != null) {
    if (link.group(0)!.contains('linkedin')) {
      r.linkedin = link.group(0)!;
    } else {
      r.website = link.group(0)!;
    }
  }

  bool isHeading(String line, List<String> words) {
    final l = line.toLowerCase().replaceAll(RegExp(r'[:\-•]'), '').trim();
    return words.any((w) => l == w || l.startsWith('$w '));
  }

  const summaryH = ['summary', 'profile', 'about', 'objective', 'الملخص', 'نبذة', 'عنّي', 'عني'];
  const expH = ['experience', 'work experience', 'employment', 'الخبرة', 'خبرة العمل', 'الخبرات'];
  const eduH = ['education', 'التعليم', 'المؤهلات'];
  const skillsH = ['skills', 'المهارات', 'مهارات'];
  const langH = ['languages', 'اللغات', 'لغات'];
  const certH = ['certifications', 'certificates', 'courses', 'الشهادات', 'الدورات'];
  const projH = ['projects', 'المشاريع', 'مشاريع'];
  const achH = ['achievements', 'awards', 'الإنجازات', 'انجازات'];

  String section = 'head';
  final summaryLines = <String>[];
  JobEntry? currentJob;
  final yearRange = RegExp(
      r'((?:19|20)\d{2})\s*[-–—toإلى]+\s*((?:19|20)\d{2}|present|now|الآن|حتى الآن)?',
      caseSensitive: false);

  for (var idx = 0; idx < lines.length; idx++) {
    final line = lines[idx];
    if (isHeading(line, summaryH)) {
      section = 'summary';
      continue;
    }
    if (isHeading(line, expH)) {
      section = 'exp';
      continue;
    }
    if (isHeading(line, eduH)) {
      section = 'edu';
      continue;
    }
    if (isHeading(line, skillsH)) {
      section = 'skills';
      continue;
    }
    if (isHeading(line, langH)) {
      section = 'lang';
      continue;
    }
    if (isHeading(line, certH)) {
      section = 'cert';
      continue;
    }
    if (isHeading(line, projH)) {
      section = 'proj';
      continue;
    }
    if (isHeading(line, achH)) {
      section = 'ach';
      continue;
    }

    switch (section) {
      case 'head':
        if (r.name.isEmpty &&
            !line.contains('@') &&
            line.split(' ').length <= 5 &&
            !RegExp(r'\d{4}').hasMatch(line)) {
          r.name = line;
        } else if (r.jobTitle.isEmpty &&
            !line.contains('@') &&
            line != r.name &&
            line.split(' ').length <= 6 &&
            !RegExp(r'\d').hasMatch(line)) {
          r.jobTitle = line;
        } else if (r.city.isEmpty &&
            !line.contains('@') &&
            line != r.name &&
            line.split(' ').length <= 3 &&
            !RegExp(r'\d').hasMatch(line)) {
          r.city = line;
        }
      case 'summary':
        summaryLines.add(line);
      case 'exp':
        final years = yearRange.firstMatch(line);
        final isBullet = RegExp(r'^[-•*]').hasMatch(line);
        if (!isBullet &&
            (years != null || (currentJob == null || currentJob.title.isEmpty))) {
          currentJob = JobEntry();
          r.jobs.add(currentJob);
          var titleLine = line;
          if (years != null) {
            currentJob.fromYear = years.group(1) ?? '';
            final to = years.group(2) ?? '';
            currentJob.toYear =
                RegExp(r'present|now|الآن', caseSensitive: false).hasMatch(to)
                    ? ''
                    : to;
            titleLine = line.replaceAll(years.group(0)!, '').trim();
          }
          final parts = titleLine
              .split(RegExp(r'\s+[-–—|]\s+|\s+at\s+|\s+في\s+'))
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (parts.isNotEmpty) currentJob.title = parts.first;
          if (parts.length > 1) currentJob.company = parts[1];
        } else if (currentJob != null) {
          final clean = line.replaceAll(RegExp(r'^[-•*\s]+'), '').trim();
          if (clean.isNotEmpty) {
            currentJob.setBullets([...currentJob.effectiveBullets, clean]);
          }
        }
      case 'edu':
        final year = RegExp(r'((?:19|20)\d{2})').firstMatch(line);
        final clean = line
            .replaceAll(RegExp(r'^[-•*\s]+'), '')
            .replaceAll(year?.group(0) ?? '', '')
            .replaceAll(RegExp(r'[-–—,]\s*$'), '')
            .trim();
        if (clean.isNotEmpty) {
          final parts = clean
              .split(RegExp(r'\s+[-–—|]\s+'))
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          r.education.add(EduEntry(
            degree: parts.isNotEmpty ? parts.first : clean,
            school: parts.length > 1 ? parts[1] : '',
            year: year?.group(1) ?? '',
          ));
        }
      case 'skills':
        for (final s in line.split(RegExp(r'[,•|/]'))) {
          final v = s.replaceAll(RegExp(r'^[-*\s]+'), '').trim();
          if (v.isNotEmpty && v.length <= 40 && !r.skills.contains(v)) {
            r.skills.add(v);
          }
        }
      case 'lang':
        for (final s in line.split(RegExp(r'[,•|]'))) {
          final v = s.replaceAll(RegExp(r'^[-*\s]+'), '').trim();
          if (v.isEmpty) continue;
          final name = v.split('(').first.trim();
          var level = 1;
          final lv = v.toLowerCase();
          if (lv.contains('native') || lv.contains('أم')) level = 3;
          if (lv.contains('fluent') || lv.contains('بطلاقة')) level = 2;
          if (lv.contains('basic') || lv.contains('أساسي')) level = 0;
          if (name.isNotEmpty) r.languages.add(LangEntry(name: name, level: level));
        }
      case 'cert':
        r.certifications
            .add(line.replaceAll(RegExp(r'^[-•*\s]+'), '').trim());
      case 'proj':
        final clean = line.replaceAll(RegExp(r'^[-•*\s]+'), '').trim();
        if (clean.isNotEmpty) {
          r.projects.add(ProjectEntry(title: clean));
        }
      case 'ach':
        r.achievements.add(line.replaceAll(RegExp(r'^[-•*\s]+'), '').trim());
    }
  }
  r.summary = summaryLines.join(' ').trim();
  r.jobs.removeWhere((j) => j.title.trim().isEmpty);
  if (r.skills.length > 14) r.skills = r.skills.take(14).toList();
  return r;
}

/// Applies AI-structured JSON (from the proxy `structure` task) onto
/// a resume. Defensive: unknown/missing fields stay as parsed.
Resume applyStructuredJson(Resume base, Map<String, dynamic> j) {
  String s(String k) => (j[k] as String? ?? '').trim();
  if (s('name').isNotEmpty) base.name = s('name');
  if (s('jobTitle').isNotEmpty) base.jobTitle = s('jobTitle');
  if (s('email').isNotEmpty) base.email = s('email');
  if (s('phone').isNotEmpty) base.phone = s('phone');
  if (s('city').isNotEmpty) base.city = s('city');
  if (s('linkedin').isNotEmpty) base.linkedin = s('linkedin');
  if (s('website').isNotEmpty) base.website = s('website');
  if (s('summary').isNotEmpty) base.summary = s('summary');
  final jobs = j['jobs'];
  if (jobs is List && jobs.isNotEmpty) {
    base.jobs = [
      for (final e in jobs.whereType<Map<String, dynamic>>())
        JobEntry(
          title: '${e['title'] ?? ''}',
          company: '${e['company'] ?? ''}',
          fromYear: '${e['fromYear'] ?? ''}',
          toYear: '${e['toYear'] ?? ''}',
          bullets: ((e['bullets'] as List?) ?? [])
              .map((b) => '$b')
              .where((b) => b.trim().isNotEmpty)
              .toList(),
        ),
    ].where((job) => job.title.trim().isNotEmpty).toList();
  }
  final edu = j['education'];
  if (edu is List && edu.isNotEmpty) {
    base.education = [
      for (final e in edu.whereType<Map<String, dynamic>>())
        EduEntry(
          degree: '${e['degree'] ?? ''}',
          school: '${e['school'] ?? ''}',
          year: '${e['year'] ?? ''}',
        ),
    ];
  }
  final skills = j['skills'];
  if (skills is List && skills.isNotEmpty) {
    base.skills = skills.map((e) => '$e').take(14).toList();
  }
  final langs = j['languages'];
  if (langs is List && langs.isNotEmpty) {
    base.languages = [
      for (final e in langs.whereType<Map<String, dynamic>>())
        LangEntry(
          name: '${e['name'] ?? ''}',
          level: (e['level'] as num?)?.toInt().clamp(0, 3) ?? 1,
        ),
    ].where((l) => l.name.trim().isNotEmpty).toList();
  }
  final certs = j['certifications'];
  if (certs is List && certs.isNotEmpty) {
    base.certifications = certs.map((e) => '$e').toList();
  }
  final achs = j['achievements'];
  if (achs is List && achs.isNotEmpty) {
    base.achievements = achs.map((e) => '$e').toList();
  }
  return base;
}
