import 'package:material_ui/material_ui.dart';

/// The 24 resume templates. Layouts genuinely differ (single column,
/// sidebar, header band, centered, timeline, compact, spacious...),
/// not only colors. `atsSafe` templates are single-column with standard
/// headings so ATS robots read them best; design templates trade a
/// little parsing safety for looks and are labelled honestly in the UI.
enum TemplateLayout {
  single,
  headerBand,
  sidebarStart,
  sidebarEnd,
  centered,
  timeline,
  compact,
  spacious,
}

enum HeadingStyle { underline, bar, pill, plain, sideRule }

enum SkillStyle { text, chips, twoColumn }

/// How a template shows the optional user photo. ATS-safe templates
/// hide it (photo can hurt ATS / US-style hiring); design templates
/// show it in a circle or rounded square.
enum PhotoStyle { none, circle, rounded }

class ResumeTemplateDef {
  const ResumeTemplateDef({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.atsSafe,
    required this.free,
    required this.layout,
    required this.accent,
    required this.accent2,
    required this.sidebar,
    required this.fontFamily,
    required this.heading,
    required this.skills,
    this.density = 1.0,
    this.uppercaseHeadings = true,
    this.centeredName = false,
    this.photo = PhotoStyle.none,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final bool atsSafe;
  final bool free;
  final TemplateLayout layout;
  final Color accent;
  final Color accent2;

  /// Sidebar / header band background color.
  final Color sidebar;

  /// Resume font family (old repo fonts). Arabic falls back to a
  /// family with Arabic glyphs in [fontFor].
  final String fontFamily;
  final HeadingStyle heading;
  final SkillStyle skills;

  /// 0.85 compact .. 1.15 spacious.
  final double density;
  final bool uppercaseHeadings;
  final bool centeredName;
  final PhotoStyle photo;

  String name(String lang) => lang == 'ar' ? nameAr : nameEn;

  /// Font that can actually draw [lang]. Latin-only families map to
  /// Almarai/Tajawal/Amiri for Arabic so glyphs never go missing.
  String fontFor(String lang) {
    if (lang != 'ar') return fontFamily;
    return switch (fontFamily) {
      'Amiri' => 'Amiri',
      'Tajawal' => 'Tajawal',
      'Times' => 'Amiri',
      'Arial' => 'Tajawal',
      _ => 'Almarai',
    };
  }
}

const List<ResumeTemplateDef> resumeTemplates = [
  // ---- ATS-safe, single column (6 free incl. design free below) ----
  ResumeTemplateDef(id: 'clean', nameEn: 'Clean', nameAr: 'نظيف', atsSafe: true, free: true, layout: TemplateLayout.single, accent: Color(0xFF0B5563), accent2: Color(0xFF0B7A6E), sidebar: Color(0xFF0B5563), fontFamily: 'Inter', heading: HeadingStyle.underline, skills: SkillStyle.text),
  ResumeTemplateDef(id: 'classic', nameEn: 'Classic Serif', nameAr: 'كلاسيكي', atsSafe: true, free: true, layout: TemplateLayout.single, accent: Color(0xFF333333), accent2: Color(0xFF7C5C2E), sidebar: Color(0xFF333333), fontFamily: 'Times', heading: HeadingStyle.plain, skills: SkillStyle.text, uppercaseHeadings: false),
  ResumeTemplateDef(id: 'minimal', nameEn: 'Minimal', nameAr: 'بسيط جدا', atsSafe: true, free: true, layout: TemplateLayout.spacious, accent: Color(0xFF111827), accent2: Color(0xFF6B7280), sidebar: Color(0xFF111827), fontFamily: 'Roboto', heading: HeadingStyle.plain, skills: SkillStyle.text, density: 1.15, uppercaseHeadings: false),
  ResumeTemplateDef(id: 'compact', nameEn: 'Compact Pro', nameAr: 'مضغوط', atsSafe: true, free: false, layout: TemplateLayout.compact, accent: Color(0xFF1D4ED8), accent2: Color(0xFF0EA5E9), sidebar: Color(0xFF1E3A8A), fontFamily: 'Arial', heading: HeadingStyle.bar, skills: SkillStyle.twoColumn, density: 0.85),
  ResumeTemplateDef(id: 'executive', nameEn: 'Executive', nameAr: 'تنفيذي', atsSafe: true, free: false, layout: TemplateLayout.single, accent: Color(0xFF0F2A44), accent2: Color(0xFFC5A880), sidebar: Color(0xFF0F2A44), fontFamily: 'Times', heading: HeadingStyle.sideRule, skills: SkillStyle.text, density: 1.05),
  ResumeTemplateDef(id: 'academic', nameEn: 'Academic', nameAr: 'أكاديمي', atsSafe: true, free: false, layout: TemplateLayout.single, accent: Color(0xFF4A2C6D), accent2: Color(0xFF7C5C2E), sidebar: Color(0xFF4A2C6D), fontFamily: 'Amiri', heading: HeadingStyle.underline, skills: SkillStyle.twoColumn, uppercaseHeadings: false),
  ResumeTemplateDef(id: 'timeline', nameEn: 'Timeline', nameAr: 'خط زمني', atsSafe: true, free: false, layout: TemplateLayout.timeline, accent: Color(0xFF0B7A6E), accent2: Color(0xFFFF7A1A), sidebar: Color(0xFF064E5C), fontFamily: 'Inter', heading: HeadingStyle.pill, skills: SkillStyle.chips),
  ResumeTemplateDef(id: 'mono', nameEn: 'Mono Type', nameAr: 'آلة كاتبة', atsSafe: true, free: false, layout: TemplateLayout.compact, accent: Color(0xFF000000), accent2: Color(0xFF555555), sidebar: Color(0xFF000000), fontFamily: 'Arial', heading: HeadingStyle.bar, skills: SkillStyle.text, density: 0.92),
  // ---- Design templates ----
  ResumeTemplateDef(id: 'modern', nameEn: 'Modern Violet', nameAr: 'عصري بنفسجي', atsSafe: false, free: true, layout: TemplateLayout.headerBand, accent: Color(0xFF5B21B6), accent2: Color(0xFFFF7A1A), sidebar: Color(0xFF5B21B6), fontFamily: 'Inter', heading: HeadingStyle.underline, skills: SkillStyle.chips, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'bold', nameEn: 'Bold Orange', nameAr: 'جريء برتقالي', atsSafe: false, free: true, layout: TemplateLayout.headerBand, accent: Color(0xFFEA580C), accent2: Color(0xFF0B5563), sidebar: Color(0xFFEA580C), fontFamily: 'Roboto', heading: HeadingStyle.bar, skills: SkillStyle.chips, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'teal-side', nameEn: 'Teal Sidebar', nameAr: 'جانبي أخضر', atsSafe: false, free: true, layout: TemplateLayout.sidebarStart, accent: Color(0xFF0B5563), accent2: Color(0xFFFFB000), sidebar: Color(0xFF064E5C), fontFamily: 'Tajawal', heading: HeadingStyle.underline, skills: SkillStyle.text, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'navy-side', nameEn: 'Navy Sidebar', nameAr: 'جانبي كحلي', atsSafe: false, free: false, layout: TemplateLayout.sidebarStart, accent: Color(0xFF123A6D), accent2: Color(0xFF38BDF8), sidebar: Color(0xFF0F2A44), fontFamily: 'Inter', heading: HeadingStyle.plain, skills: SkillStyle.text, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'rose-side', nameEn: 'Rose Sidebar', nameAr: 'جانبي وردي', atsSafe: false, free: false, layout: TemplateLayout.sidebarEnd, accent: Color(0xFFBE185D), accent2: Color(0xFFF59E0B), sidebar: Color(0xFF831843), fontFamily: 'Tajawal', heading: HeadingStyle.pill, skills: SkillStyle.chips, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'forest', nameEn: 'Forest', nameAr: 'غابة', atsSafe: false, free: false, layout: TemplateLayout.sidebarStart, accent: Color(0xFF166534), accent2: Color(0xFF84CC16), sidebar: Color(0xFF14532D), fontFamily: 'Roboto', heading: HeadingStyle.sideRule, skills: SkillStyle.text, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'sunset', nameEn: 'Sunset Band', nameAr: 'غروب', atsSafe: false, free: false, layout: TemplateLayout.headerBand, accent: Color(0xFFC2410C), accent2: Color(0xFF7C2D12), sidebar: Color(0xFF9A3412), fontFamily: 'Arial', heading: HeadingStyle.pill, skills: SkillStyle.chips, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'ocean', nameEn: 'Ocean', nameAr: 'محيط', atsSafe: false, free: false, layout: TemplateLayout.headerBand, accent: Color(0xFF0369A1), accent2: Color(0xFF06B6D4), sidebar: Color(0xFF075985), fontFamily: 'Inter', heading: HeadingStyle.underline, skills: SkillStyle.twoColumn, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'elegant', nameEn: 'Elegant Gold', nameAr: 'أنيق ذهبي', atsSafe: false, free: false, layout: TemplateLayout.centered, accent: Color(0xFF7C5C2E), accent2: Color(0xFFB45309), sidebar: Color(0xFF7C5C2E), fontFamily: 'Amiri', heading: HeadingStyle.plain, skills: SkillStyle.text, density: 1.12, uppercaseHeadings: false, centeredName: true, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'centered', nameEn: 'Centered', nameAr: 'في الوسط', atsSafe: false, free: false, layout: TemplateLayout.centered, accent: Color(0xFF334155), accent2: Color(0xFF0EA5E9), sidebar: Color(0xFF334155), fontFamily: 'Roboto', heading: HeadingStyle.underline, skills: SkillStyle.chips, centeredName: true, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'creative', nameEn: 'Creative Pop', nameAr: 'إبداعي', atsSafe: false, free: false, layout: TemplateLayout.sidebarEnd, accent: Color(0xFFDB2777), accent2: Color(0xFF2563EB), sidebar: Color(0xFF581CA8), fontFamily: 'Inter', heading: HeadingStyle.pill, skills: SkillStyle.chips, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'slate', nameEn: 'Slate Grid', nameAr: 'رمادي منظم', atsSafe: false, free: false, layout: TemplateLayout.compact, accent: Color(0xFF475569), accent2: Color(0xFFF97316), sidebar: Color(0xFF334155), fontFamily: 'Arial', heading: HeadingStyle.bar, skills: SkillStyle.twoColumn, density: 0.88, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'sand', nameEn: 'Warm Sand', nameAr: 'رمل دافئ', atsSafe: false, free: false, layout: TemplateLayout.spacious, accent: Color(0xFF92400E), accent2: Color(0xFFD97706), sidebar: Color(0xFF78350F), fontFamily: 'Tajawal', heading: HeadingStyle.sideRule, skills: SkillStyle.text, density: 1.12, uppercaseHeadings: false, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'royal', nameEn: 'Royal', nameAr: 'ملكي', atsSafe: false, free: false, layout: TemplateLayout.headerBand, accent: Color(0xFF581CA8), accent2: Color(0xFFC5A880), sidebar: Color(0xFF3B0764), fontFamily: 'Amiri', heading: HeadingStyle.plain, skills: SkillStyle.text, uppercaseHeadings: false, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'fresh', nameEn: 'Fresh Mint', nameAr: 'نعناع منعش', atsSafe: false, free: false, layout: TemplateLayout.sidebarStart, accent: Color(0xFF0F766E), accent2: Color(0xFF34D399), sidebar: Color(0xFF115E59), fontFamily: 'Roboto', heading: HeadingStyle.pill, skills: SkillStyle.chips, photo: PhotoStyle.circle),
  ResumeTemplateDef(id: 'charcoal', nameEn: 'Charcoal', nameAr: 'فحمي', atsSafe: false, free: false, layout: TemplateLayout.sidebarEnd, accent: Color(0xFF1F2937), accent2: Color(0xFFF59E0B), sidebar: Color(0xFF111827), fontFamily: 'Inter', heading: HeadingStyle.bar, skills: SkillStyle.text, photo: PhotoStyle.circle),
];

ResumeTemplateDef templateById(String id) => resumeTemplates.firstWhere(
      (t) => t.id == id,
      orElse: () => resumeTemplates.first,
    );

/// Old 4-template ids from the thin build map onto the new set.
String migrateTemplateId(String? raw) => switch (raw) {
      'basic' || null || '' => 'clean',
      'modern' => 'modern',
      'bold' => 'bold',
      'elegant' => 'elegant',
      _ => templateById(raw).id,
    };
