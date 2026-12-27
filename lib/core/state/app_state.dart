import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../model/resume.dart';

final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('overridden in main'),
);

class AppState {
  const AppState({
    this.lang = 'en',
    this.onboarded = false,
    this.paywallSeen = false,
    this.resumes = const [],
    this.rewardedTemplateUnlocks = const {},
    this.aiUsesToday = 0,
    this.aiUsesTotal = 0,
    this.aiBonusTotal = 0,
  });

  final String lang;
  final bool onboarded;

  /// The paywall shows once after onboarding / first value, never again
  /// on its own (owner rule).
  final bool paywallSeen;
  final List<Resume> resumes;

  /// Resume id -> template id unlocked by one rewarded video.
  final Map<String, String> rewardedTemplateUnlocks;

  /// AI uses today (Pro daily cap), total uses + rewarded bonus
  /// uses (free: 1 free use, then +1 per rewarded video).
  final int aiUsesToday;
  final int aiUsesTotal;
  final int aiBonusTotal;

  bool get isAr => lang == 'ar';

  AppState copyWith({
    String? lang,
    bool? onboarded,
    bool? paywallSeen,
    List<Resume>? resumes,
    Map<String, String>? rewardedTemplateUnlocks,
    int? aiUsesToday,
    int? aiUsesTotal,
    int? aiBonusTotal,
  }) =>
      AppState(
        lang: lang ?? this.lang,
        onboarded: onboarded ?? this.onboarded,
        paywallSeen: paywallSeen ?? this.paywallSeen,
        resumes: resumes ?? this.resumes,
        rewardedTemplateUnlocks:
            rewardedTemplateUnlocks ?? this.rewardedTemplateUnlocks,
        aiUsesToday: aiUsesToday ?? this.aiUsesToday,
        aiUsesTotal: aiUsesTotal ?? this.aiUsesTotal,
        aiBonusTotal: aiBonusTotal ?? this.aiBonusTotal,
      );
}

class AppStateNotifier extends Notifier<AppState> {
  static const _langKey = 'lang';
  static const _onboardedKey = 'onboarded';
  static const _paywallSeenKey = 'paywall_seen';
  static const _resumesKey = 'resumes_v1';
  static const _unlocksKey = 'rewarded_template_unlocks';
  static const _aiDayKey = 'ai_day';
  static const _aiUsesKey = 'ai_uses';
  static const _aiBonusKey = 'ai_bonus_total';
  static const _aiTotalKey = 'ai_uses_total';

  @override
  AppState build() {
    final prefs = ref.watch(prefsProvider);
    List<Resume> resumes = [];
    try {
      final raw = prefs.getString(_resumesKey);
      if (raw != null && raw.isNotEmpty) {
        resumes = (jsonDecode(raw) as List)
            .map((e) => Resume.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      resumes = [];
    }
    Map<String, String> unlocks = {};
    try {
      final raw = prefs.getString(_unlocksKey);
      if (raw != null && raw.isNotEmpty) {
        unlocks = (jsonDecode(raw) as Map)
            .map((k, v) => MapEntry('$k', '$v'));
      }
    } catch (_) {
      unlocks = {};
    }
    final today = _today();
    final sameDay = prefs.getString(_aiDayKey) == today;
    return AppState(
      lang: prefs.getString(_langKey) ?? 'en',
      onboarded: prefs.getBool(_onboardedKey) ?? false,
      paywallSeen: prefs.getBool(_paywallSeenKey) ?? false,
      resumes: resumes,
      rewardedTemplateUnlocks: unlocks,
      aiUsesToday: sameDay ? (prefs.getInt(_aiUsesKey) ?? 0) : 0,
      aiUsesTotal: prefs.getInt(_aiTotalKey) ?? 0,
      aiBonusTotal: prefs.getInt(_aiBonusKey) ?? 0,
    );
  }

  SharedPreferences get _prefs => ref.read(prefsProvider);

  void setLang(String lang) {
    _prefs.setString(_langKey, lang);
    state = state.copyWith(lang: lang);
  }

  void setOnboarded() {
    _prefs.setBool(_onboardedKey, true);
    state = state.copyWith(onboarded: true);
  }

  void setPaywallSeen() {
    _prefs.setBool(_paywallSeenKey, true);
    state = state.copyWith(paywallSeen: true);
  }

  void _saveResumes(List<Resume> resumes) {
    _prefs.setString(
      _resumesKey,
      jsonEncode(resumes.map((r) => r.toJson()).toList()),
    );
    state = state.copyWith(resumes: resumes);
  }

  /// Inserts or updates [resume]. Returns false when the free limit
  /// blocks a NEW resume (caller shows the paywall).
  bool saveResume(Resume resume, {required bool pro}) {
    resume.updatedAt = DateTime.now().millisecondsSinceEpoch;
    final list = [...state.resumes];
    final i = list.indexWhere((r) => r.id == resume.id);
    if (i >= 0) {
      list[i] = resume;
    } else {
      if (!pro && list.length >= AppConfig.freeResumeLimit) return false;
      list.insert(0, resume);
    }
    _saveResumes(list);
    return true;
  }

  void deleteResume(String id) {
    _saveResumes(state.resumes.where((r) => r.id != id).toList());
  }

  Resume? resumeById(String id) {
    for (final r in state.resumes) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// One rewarded video unlocks one premium template for one resume.
  void unlockTemplate(String resumeId, ResumeTemplateDef template) {
    final unlocks = {...state.rewardedTemplateUnlocks, resumeId: template.id};
    _prefs.setString(_unlocksKey, jsonEncode(unlocks));
    state = state.copyWith(rewardedTemplateUnlocks: unlocks);
  }

  bool templateUnlocked(String resumeId, ResumeTemplateDef template,
      {required bool pro}) {
    if (template.free || pro) return true;
    return state.rewardedTemplateUnlocks[resumeId] == template.id;
  }

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  void _rollAiDay() {
    if (_prefs.getString(_aiDayKey) != _today()) {
      _prefs.setString(_aiDayKey, _today());
      _prefs.setInt(_aiUsesKey, 0);
      state = state.copyWith(aiUsesToday: 0);
    }
  }

  /// Free: 1 use total, +1 per rewarded video. Pro: daily cap.
  bool aiAllowed({required bool pro}) {
    _rollAiDay();
    if (pro) return state.aiUsesToday < AppConfig.aiProDailyLimit;
    return state.aiUsesTotal <
        AppConfig.aiFreeUses + state.aiBonusTotal;
  }

  int aiUsesLeft({required bool pro}) {
    if (pro) return AppConfig.aiProDailyLimit - state.aiUsesToday;
    return AppConfig.aiFreeUses + state.aiBonusTotal - state.aiUsesTotal;
  }

  void recordAiUse() {
    _rollAiDay();
    final uses = state.aiUsesToday + 1;
    final total = state.aiUsesTotal + 1;
    _prefs.setInt(_aiUsesKey, uses);
    _prefs.setInt(_aiTotalKey, total);
    state = state.copyWith(aiUsesToday: uses, aiUsesTotal: total);
  }

  void grantAiBonus() {
    final bonus = state.aiBonusTotal + AppConfig.aiRewardedBonus;
    _prefs.setInt(_aiBonusKey, bonus);
    state = state.copyWith(aiBonusTotal: bonus);
  }
}

final appStateProvider =
    NotifierProvider<AppStateNotifier, AppState>(AppStateNotifier.new);
