import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Owner-rules guard: Latin digits only, no Turkish number in lib/, the
/// WhatsApp number never rendered as text, no other app's ids, no
/// template residue.
void main() {
  final libFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  test('no Arabic-Indic digits anywhere in lib', () {
    final bad = RegExp(r'[٠-٩۰-۹]');
    for (final f in libFiles) {
      expect(bad.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('no Turkish phone number and no other app residue in lib', () {
    for (final f in libFiles) {
      final text = f.readAsStringSync();
      expect(text.contains('905510185488'), isFalse, reason: f.path);
      expect(text.toLowerCase().contains('pelvic'), isFalse, reason: f.path);
      expect(text.contains('mileagetracker'), isFalse, reason: f.path);
    }
  });

  test('no AI key or secret patterns in lib', () {
    final bad = RegExp(r'sk-[A-Za-z0-9_-]{16,}|sk-or-|OPENROUTER_API_KEY\s*=|apiKey\s*=\s*\'');
    for (final f in libFiles) {
      expect(bad.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('no placeholder text in lib', () {
    for (final f in libFiles) {
      final text = f.readAsStringSync().toLowerCase();
      expect(text.contains('lorem ipsum'), isFalse, reason: f.path);
      expect(text.contains('todo: implement'), isFalse, reason: f.path);
    }
  });

  test('whatsapp number is never a Text widget', () {
    for (final f in libFiles) {
      final text = f.readAsStringSync();
      expect(text.contains("Text('963"), isFalse, reason: f.path);
      expect(text.contains('Text(AppConfig.whatsappNumber'), isFalse,
          reason: f.path);
    }
  });

  test('android package and label are this app', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('com.roidnet.airesumebuilder.atscv'));
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('AI Resume Builder ATS CV'));
    expect(manifest.toLowerCase().contains('pelvic'), isFalse);
  });
}
