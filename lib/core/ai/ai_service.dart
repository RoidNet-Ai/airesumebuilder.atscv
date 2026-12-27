import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

/// Result of one AI improve call. Never throws to the UI: failure is a
/// clear state so the wizard can fall back to the ready-text bank.
class AiResult {
  const AiResult.ok(this.text) : error = null;
  const AiResult.fail(this.error) : text = null;

  final String? text;

  /// One of: not_configured, offline, timeout, daily_limit, server.
  final String? error;

  bool get ok => text != null && text!.trim().isNotEmpty;
}

/// AI writing through our proxy (Cloudflare Worker). No AI key ships
/// in the app; the Worker holds any provider secret server-side.
/// Prompt rules (same language, simple words, never invent employers/
/// dates/numbers) are enforced again in the Worker system prompt.
class AiService {
  AiService(this._prefs);

  final SharedPreferences _prefs;

  static const _deviceKey = 'ai_device_id';

  String get _deviceId {
    var id = _prefs.getString(_deviceKey);
    if (id == null || id.isEmpty) {
      final rnd = Random.secure();
      id = List.generate(
        24,
        (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[rnd.nextInt(36)],
      ).join();
      _prefs.setString(_deviceKey, id);
    }
    return id;
  }

  bool get isConfigured => AppConfig.aiProxyUrl.trim().isNotEmpty;

  /// task: summary | bullets | cover
  Future<AiResult> improve({
    required String task,
    required String lang,
    required String text,
    String jobTitle = '',
    String category = '',
  }) async {
    if (!isConfigured) return const AiResult.fail('not_configured');
    if (text.trim().isEmpty) return const AiResult.fail('server');
    try {
      final resp = await http
          .post(
            Uri.parse('${AppConfig.aiProxyUrl}/v1/improve'),
            headers: {
              'Content-Type': 'application/json',
              'X-Device-Id': _deviceId,
            },
            body: jsonEncode({
              'task': task,
              'lang': lang,
              'text': text.length > (task == 'structure' ? 10000 : 4000)
            ? text.substring(0, task == 'structure' ? 10000 : 4000)
            : text,
              'jobTitle': jobTitle,
              'category': category,
            }),
          )
          .timeout(const Duration(seconds: 35));
      if (resp.statusCode == 429) {
        return const AiResult.fail('daily_limit');
      }
      if (resp.statusCode != 200) return const AiResult.fail('server');
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (data['ok'] == true && data['text'] is String) {
        return AiResult.ok((data['text'] as String).trim());
      }
      return const AiResult.fail('server');
    } on http.ClientException {
      return const AiResult.fail('offline');
    } catch (e) {
      if ('$e'.contains('TimeoutException')) {
        return const AiResult.fail('timeout');
      }
      return const AiResult.fail('offline');
    }
  }
}
