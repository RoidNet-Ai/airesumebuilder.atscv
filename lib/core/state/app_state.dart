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
  });

  final String lang;
  final bool onboarded;

  /// The paywall shows once after onboarding / first value, never again
  /// on its own (owner rule).
  final bool paywallSeen;
  final List<Resume> resumes;

  /// Resume id -> template name unlocked by one rewarded video.
  final Map<String, String> rewardedTemplateUnlocks;

  bool get isAr => lang == 'ar';

  AppState copyWith({
    String? lang,
    bool? onboarded,
    bool? paywallSeen,
    List<Resume>? resumes,
    Map<String, String>? rewardedTemplateUnlocks,
  }) =>
      AppState(
        lang: lang ?? this.lang,
        onboarded: onboarded ?? this.onboarded,
        paywallSeen: paywallSeen ?? this.paywallSeen,
        resumes: resumes ?? this.resumes,
        rewardedTemplateUnlocks:
            rewardedTemplateUnlocks ?? this.rewardedTemplateUnlocks,
      );
}

class AppStateNotifier extends Notifier<AppState> {
  static const _langKey = 'lang';
  static const _onboardedKey = 'onboarded';
  static const _paywallSeenKey = 'paywall_seen';
  static const _resumesKey = 'resumes_v1';
  static const _unlocksKey = 'rewarded_template_unlocks';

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
    return AppState(
      lang: prefs.getString(_langKey) ?? 'en',
      onboarded: prefs.getBool(_onboardedKey) ?? false,
      paywallSeen: prefs.getBool(_paywallSeenKey) ?? false,
      resumes: resumes,
      rewardedTemplateUnlocks: unlocks,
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
  void unlockTemplate(String resumeId, ResumeTemplate template) {
    final unlocks = {...state.rewardedTemplateUnlocks, resumeId: template.name};
    _prefs.setString(_unlocksKey, jsonEncode(unlocks));
    state = state.copyWith(rewardedTemplateUnlocks: unlocks);
  }

  bool templateUnlocked(String resumeId, ResumeTemplate template,
      {required bool pro}) {
    if (template.isFree || pro) return true;
    return state.rewardedTemplateUnlocks[resumeId] == template.name;
  }
}

final appStateProvider =
    NotifierProvider<AppStateNotifier, AppState>(AppStateNotifier.new);
