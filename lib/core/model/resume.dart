import 'dart:convert';

import 'templates.dart';

export 'ats.dart';
export 'content.dart';
export 'templates.dart';

/// One job in the experience section. [bullets] is the rich form
/// (3-5 achievement lines); [details] is kept for old saved resumes
/// and mirrors the bullets joined, so nothing old breaks.
class JobEntry {
  JobEntry({
    this.title = '',
    this.company = '',
    this.fromYear = '',
    this.toYear = '',
    this.details = '',
    List<String>? bullets,
  }) : bullets = bullets ?? [];

  String title;
  String company;
  String fromYear;
  String toYear;
  String details;
  List<String> bullets;

  /// Bullets to show: explicit bullets, else old details split by line.
  List<String> get effectiveBullets {
    final clean = bullets.where((b) => b.trim().isNotEmpty).toList();
    if (clean.isNotEmpty) return clean;
    return details
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  void setBullets(List<String> value) {
    bullets = value.where((b) => b.trim().isNotEmpty).toList();
    details = bullets.join('\n');
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'company': company,
        'fromYear': fromYear,
        'toYear': toYear,
        'details': details,
        'bullets': bullets,
      };

  factory JobEntry.fromJson(Map<String, dynamic> j) => JobEntry(
        title: j['title'] as String? ?? '',
        company: j['company'] as String? ?? '',
        fromYear: j['fromYear'] as String? ?? '',
        toYear: j['toYear'] as String? ?? '',
        details: j['details'] as String? ?? '',
        bullets: ((j['bullets'] as List?) ?? []).map((e) => '$e').toList(),
      );
}

/// One school / degree in the education section.
class EduEntry {
  EduEntry({this.school = '', this.degree = '', this.year = ''});

  String school;
  String degree;
  String year;

  Map<String, dynamic> toJson() =>
      {'school': school, 'degree': degree, 'year': year};

  factory EduEntry.fromJson(Map<String, dynamic> j) => EduEntry(
        school: j['school'] as String? ?? '',
        degree: j['degree'] as String? ?? '',
        year: j['year'] as String? ?? '',
      );
}

/// A language the user speaks, with a simple level (0 basic .. 3 native).
class LangEntry {
  LangEntry({this.name = '', this.level = 1});

  String name;
  int level;

  Map<String, dynamic> toJson() => {'name': name, 'level': level};

  factory LangEntry.fromJson(Map<String, dynamic> j) => LangEntry(
        name: j['name'] as String? ?? '',
        level: (j['level'] as num?)?.toInt() ?? 1,
      );
}

/// One project (optional section).
class ProjectEntry {
  ProjectEntry({this.title = '', this.details = '', this.link = ''});

  String title;
  String details;
  String link;

  Map<String, dynamic> toJson() =>
      {'title': title, 'details': details, 'link': link};

  factory ProjectEntry.fromJson(Map<String, dynamic> j) => ProjectEntry(
        title: j['title'] as String? ?? '',
        details: j['details'] as String? ?? '',
        link: j['link'] as String? ?? '',
      );
}

/// One saved resume. Everything the wizard asks, nothing more.
class Resume {
  Resume({
    required this.id,
    this.name = '',
    this.jobTitle = '',
    this.categoryId = 'other',
    this.email = '',
    this.phone = '',
    this.city = '',
    this.linkedin = '',
    this.website = '',
    this.summary = '',
    List<JobEntry>? jobs,
    List<EduEntry>? education,
    List<String>? skills,
    List<LangEntry>? languages,
    List<ProjectEntry>? projects,
    List<String>? certifications,
    List<String>? achievements,
    this.coverLetter = '',
    this.photoBase64 = '',
    this.showPhoto = true,
    this.contentLang = '',
    this.templateId = 'clean',
    this.updatedAt = 0,
  })  : jobs = jobs ?? [],
        education = education ?? [],
        skills = skills ?? [],
        languages = languages ?? [],
        projects = projects ?? [],
        certifications = certifications ?? [],
        achievements = achievements ?? [];

  final String id;
  String name;
  String jobTitle;
  String categoryId;
  String email;
  String phone;
  String city;
  String linkedin;
  String website;
  String summary;
  List<JobEntry> jobs;
  List<EduEntry> education;
  List<String> skills;
  List<LangEntry> languages;
  List<ProjectEntry> projects;
  List<String> certifications;
  List<String> achievements;
  String coverLetter;

  /// Optional user photo, square-cropped JPEG base64, on-device only.
  String photoBase64;
  bool showPhoto;

  /// Resume content language ('en'/'ar'), '' = follow UI language.
  String contentLang;
  String templateId;
  int updatedAt;

  ResumeTemplateDef get template => templateById(templateId);

  String get displayTitle => name.trim().isEmpty ? 'Resume' : name.trim();

  /// Every word on the resume, for ATS length/keyword checks.
  String get allText => [
        name,
        jobTitle,
        email,
        phone,
        city,
        linkedin,
        website,
        summary,
        for (final j in jobs) ...[
          j.title,
          j.company,
          j.fromYear,
          j.toYear,
          ...j.effectiveBullets,
        ],
        for (final e in education) ...[e.degree, e.school, e.year],
        ...skills,
        for (final l in languages) l.name,
        for (final p in projects) ...[p.title, p.details, p.link],
        ...certifications,
        ...achievements,
      ].join(' ');

  int get wordCount =>
      allText.split(RegExp(r'\s+')).where((w) => w.trim().isNotEmpty).length;

  /// Rough years of experience from job start years (0 when unknown).
  int get experienceYears {
    final years = jobs
        .map((j) => int.tryParse(j.fromYear.trim()))
        .whereType<int>()
        .toList();
    if (years.isEmpty) return 0;
    final earliest = years.reduce((a, b) => a < b ? a : b);
    final now = DateTime.now().year;
    final span = now - earliest;
    return span < 0 ? 0 : span;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'jobTitle': jobTitle,
        'categoryId': categoryId,
        'email': email,
        'phone': phone,
        'city': city,
        'linkedin': linkedin,
        'website': website,
        'summary': summary,
        'jobs': jobs.map((e) => e.toJson()).toList(),
        'education': education.map((e) => e.toJson()).toList(),
        'skills': skills,
        'languages': languages.map((e) => e.toJson()).toList(),
        'projects': projects.map((e) => e.toJson()).toList(),
        'certifications': certifications,
        'achievements': achievements,
        'coverLetter': coverLetter,
        'photoBase64': photoBase64,
        'showPhoto': showPhoto,
        'contentLang': contentLang,
        'template': templateId,
        'updatedAt': updatedAt,
      };

  factory Resume.fromJson(Map<String, dynamic> j) => Resume(
        id: j['id'] as String? ?? '',
        name: j['name'] as String? ?? '',
        jobTitle: j['jobTitle'] as String? ?? '',
        categoryId: j['categoryId'] as String? ?? 'other',
        email: j['email'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        city: j['city'] as String? ?? '',
        linkedin: j['linkedin'] as String? ?? '',
        website: j['website'] as String? ?? '',
        summary: j['summary'] as String? ?? '',
        jobs: ((j['jobs'] as List?) ?? [])
            .map((e) => JobEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        education: ((j['education'] as List?) ?? [])
            .map((e) => EduEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        skills: ((j['skills'] as List?) ?? []).map((e) => '$e').toList(),
        languages: ((j['languages'] as List?) ?? [])
            .map((e) => LangEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        projects: ((j['projects'] as List?) ?? [])
            .map((e) => ProjectEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        certifications:
            ((j['certifications'] as List?) ?? []).map((e) => '$e').toList(),
        achievements:
            ((j['achievements'] as List?) ?? []).map((e) => '$e').toList(),
        coverLetter: j['coverLetter'] as String? ?? '',
        photoBase64: j['photoBase64'] as String? ?? '',
        showPhoto: j['showPhoto'] as bool? ?? true,
        contentLang: j['contentLang'] as String? ?? '',
        templateId: migrateTemplateId(j['template'] as String?),
        updatedAt: (j['updatedAt'] as num?)?.toInt() ?? 0,
      );

  String encode() => jsonEncode(toJson());
}

// Wizard step indexes (shared by the wizard and the ATS fix buttons).
const int stepName = 0;
const int stepJob = 1;
const int stepCategory = 2;
const int stepContact = 3;
const int stepPhoto = 4;
const int stepSummary = 5;
const int stepExperience = 6;
const int stepEducation = 7;
const int stepSkills = 8;
const int stepLanguages = 9;
const int stepExtras = 10;
const int stepCover = 11;
const int stepTemplate = 12;
const int stepAts = 13;
const int stepPreview = 14;
const int wizardSteps = 15;
