
import 'dart:convert';

/// One job in the experience section.
class JobEntry {
  JobEntry({
    this.title = '',
    this.company = '',
    this.fromYear = '',
    this.toYear = '',
    this.details = '',
  });

  String title;
  String company;
  String fromYear;
  String toYear;
  String details;

  Map<String, dynamic> toJson() => {
        'title': title,
        'company': company,
        'fromYear': fromYear,
        'toYear': toYear,
        'details': details,
      };

  factory JobEntry.fromJson(Map<String, dynamic> j) => JobEntry(
        title: j['title'] as String? ?? '',
        company: j['company'] as String? ?? '',
        fromYear: j['fromYear'] as String? ?? '',
        toYear: j['toYear'] as String? ?? '',
        details: j['details'] as String? ?? '',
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

/// Resume looks. `basic` is free; the rest are Pro (or one rewarded
/// video unlocks one look for one resume).
enum ResumeTemplate { basic, modern, bold, elegant }

extension ResumeTemplateX on ResumeTemplate {
  bool get isFree => this == ResumeTemplate.basic;
  String get labelKey => switch (this) {
        ResumeTemplate.basic => 'templateBasic',
        ResumeTemplate.modern => 'templateModern',
        ResumeTemplate.bold => 'templateBold',
        ResumeTemplate.elegant => 'templateElegant',
      };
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
    this.summary = '',
    List<JobEntry>? jobs,
    List<EduEntry>? education,
    List<String>? skills,
    List<LangEntry>? languages,
    this.template = ResumeTemplate.basic,
    this.updatedAt = 0,
  })  : jobs = jobs ?? [],
        education = education ?? [],
        skills = skills ?? [],
        languages = languages ?? [];

  final String id;
  String name;
  String jobTitle;
  String categoryId;
  String email;
  String phone;
  String city;
  String summary;
  List<JobEntry> jobs;
  List<EduEntry> education;
  List<String> skills;
  List<LangEntry> languages;
  ResumeTemplate template;
  int updatedAt;

  String get displayTitle =>
      name.trim().isEmpty ? 'Resume' : name.trim();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'jobTitle': jobTitle,
        'categoryId': categoryId,
        'email': email,
        'phone': phone,
        'city': city,
        'summary': summary,
        'jobs': jobs.map((e) => e.toJson()).toList(),
        'education': education.map((e) => e.toJson()).toList(),
        'skills': skills,
        'languages': languages.map((e) => e.toJson()).toList(),
        'template': template.name,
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
        template: ResumeTemplate.values.firstWhere(
          (t) => t.name == j['template'],
          orElse: () => ResumeTemplate.basic,
        ),
        updatedAt: (j['updatedAt'] as num?)?.toInt() ?? 0,
      );

  String encode() => jsonEncode(toJson());
}

/// Smart offline suggestions per job category: ready summaries, skills and
/// experience sentences the user taps and edits. No server, no waiting.
class JobCategory {
  const JobCategory({
    required this.id,
    required this.labelEn,
    required this.labelAr,
    required this.summariesEn,
    required this.summariesAr,
    required this.skillsEn,
    required this.skillsAr,
    required this.bulletsEn,
    required this.bulletsAr,
  });

  final String id;
  final String labelEn;
  final String labelAr;
  final List<String> summariesEn;
  final List<String> summariesAr;
  final List<String> skillsEn;
  final List<String> skillsAr;
  final List<String> bulletsEn;
  final List<String> bulletsAr;

  String label(String lang) => lang == 'ar' ? labelAr : labelEn;
  List<String> summaries(String lang) => lang == 'ar' ? summariesAr : summariesEn;
  List<String> skills(String lang) => lang == 'ar' ? skillsAr : skillsEn;
  List<String> bullets(String lang) => lang == 'ar' ? bulletsAr : bulletsEn;
}

const List<JobCategory> jobCategories = [
  JobCategory(
    id: 'sales', labelEn: 'Sales & Shops', labelAr: 'مبيعات ومحلات',
    summariesEn: ['Friendly sales assistant who helps customers find what they need and keeps the shop clean and full.', 'Hard-working seller with a smile. I listen first, then I help the customer buy with confidence.', 'I love helping people. I know products well and I make every customer feel welcome.'], summariesAr: ['مساعد مبيعات ودود يساعد الزبائن في إيجاد ما يحتاجونه ويحافظ على نظافة المحل وترتيبه.', 'بائع مجتهد بابتسامة. أستمع أولا، ثم أساعد الزبون على الشراء بثقة.', 'أحب مساعدة الناس. أعرف المنتجات جيدا وأجعل كل زبون يشعر بالترحيب.'],
    skillsEn: ['Customer service', 'Cash register', 'Product display', 'Stock counting', 'Upselling', 'Teamwork', 'Patience', 'Communication', 'POS system', 'Cleaning', 'Opening and closing', 'Returns'], skillsAr: ['خدمة الزبائن', 'الكاشير', 'عرض المنتجات', 'جرد المخزون', 'زيادة المبيعات', 'العمل الجماعي', 'الصبر', 'التواصل', 'نظام نقاط البيع', 'التنظيف', 'الفتح والإغلاق', 'المرتجعات'],
    bulletsEn: ['Helped customers every day and answered their questions.', 'Kept shelves full, clean and easy to shop.', 'Worked on the cash register with no mistakes.', 'Reached the monthly sales goal with the team.'], bulletsAr: ['ساعدت الزبائن كل يوم وأجبت على أسئلتهم.', 'حافظت على الرفوف ممتلئة ونظيفة وسهلة للتسوق.', 'عملت على الكاشير بدون أخطاء.', 'حققت هدف المبيعات الشهري مع الفريق.'],
  ),
  JobCategory(
    id: 'office', labelEn: 'Office & Admin', labelAr: 'مكتب وإدارة',
    summariesEn: ['Organized office assistant. I keep files, emails and appointments in perfect order.', 'Calm and accurate admin worker. I type fast and I never miss a detail.', 'I help offices run smoothly: documents, data entry and friendly front-desk service.'], summariesAr: ['مساعد مكتب منظم. أحافظ على الملفات والبريد والمواعيد في ترتيب كامل.', 'موظف إداري هادئ ودقيق. أكتب بسرعة ولا يفوتني أي تفصيل.', 'أساعد المكاتب على العمل بسلاسة: مستندات وإدخال بيانات وخدمة استقبال ودودة.'],
    skillsEn: ['Microsoft Word', 'Excel', 'Email', 'Data entry', 'Filing', 'Scheduling', 'Phone calls', 'Typing fast', 'Google Drive', 'Reports', 'Attention to detail', 'Teamwork'], skillsAr: ['Microsoft Word', 'Excel', 'البريد الإلكتروني', 'إدخال البيانات', 'الأرشفة', 'تنظيم المواعيد', 'المكالمات', 'الكتابة السريعة', 'Google Drive', 'التقارير', 'الانتباه للتفاصيل', 'العمل الجماعي'],
    bulletsEn: ['Answered emails and phone calls every day.', 'Kept files and records organized and easy to find.', 'Prepared simple reports in Excel.', 'Booked meetings and reminded the team on time.'], bulletsAr: ['أجبت على البريد والمكالمات كل يوم.', 'حافظت على الملفات والسجلات منظمة وسهلة الإيجاد.', 'أعددت تقارير بسيطة في Excel.', 'حجزت الاجتماعات وذكّرت الفريق في الوقت المناسب.'],
  ),
  JobCategory(
    id: 'tech', labelEn: 'Tech & IT', labelAr: 'تقنية ومعلوماتية',
    summariesEn: ['IT support specialist who fixes problems fast and explains things in simple words.', 'Developer who builds clean, fast apps and websites that people enjoy using.', 'Tech lover with strong problem-solving skills and a calm mind under pressure.'], summariesAr: ['أخصائي دعم تقني يصلح المشاكل بسرعة ويشرح الأمور بكلمات بسيطة.', 'مطور يبني تطبيقات ومواقع نظيفة وسريعة يستمتع الناس باستخدامها.', 'محب للتقنية بمهارات قوية في حل المشاكل وعقل هادئ تحت الضغط.'],
    skillsEn: ['Windows', 'Networking', 'Troubleshooting', 'Flutter', 'Python', 'SQL', 'Git', 'Customer support', 'Hardware repair', 'Linux', 'Problem solving', 'Documentation'], skillsAr: ['Windows', 'الشبكات', 'حل المشاكل', 'Flutter', 'Python', 'SQL', 'Git', 'دعم الزبائن', 'إصلاح الأجهزة', 'Linux', 'حل المشكلات', 'التوثيق'],
    bulletsEn: ['Fixed computer and network problems for staff.', 'Built and tested new features with the team.', 'Wrote clear help guides for users.', 'Kept systems updated and safe.'], bulletsAr: ['أصلحت مشاكل الحاسوب والشبكة للموظفين.', 'بنيت واختبرت ميزات جديدة مع الفريق.', 'كتبت أدلة مساعدة واضحة للمستخدمين.', 'حافظت على الأنظمة محدثة وآمنة.'],
  ),
  JobCategory(
    id: 'health', labelEn: 'Health & Care', labelAr: 'صحة ورعاية',
    summariesEn: ['Caring health worker who treats every patient with patience and respect.', 'Nurse assistant with a warm heart and careful hands. Safety always comes first.', 'I help patients feel calm and safe, and I support doctors and nurses every day.'], summariesAr: ['عامل صحي حنون يعامل كل مريض بصبر واحترام.', 'مساعد تمريض بقلب دافئ ويدين حذرتين. السلامة دائما أولا.', 'أساعد المرضى على الشعور بالهدوء والأمان، وأدعم الأطباء والممرضين كل يوم.'],
    skillsEn: ['Patient care', 'Vital signs', 'First aid', 'Hygiene', 'Medical records', 'Compassion', 'Teamwork', 'Night shifts', 'Elderly care', 'Medication help', 'Communication', 'Calm under pressure'], skillsAr: ['رعاية المرضى', 'العلامات الحيوية', 'الإسعافات الأولية', 'النظافة', 'السجلات الطبية', 'التعاطف', 'العمل الجماعي', 'المناوبات الليلية', 'رعاية المسنين', 'المساعدة في الأدوية', 'التواصل', 'الهدوء تحت الضغط'],
    bulletsEn: ['Helped patients with daily care and comfort.', 'Measured vital signs and wrote them down correctly.', 'Kept rooms clean and safe.', 'Supported nurses during busy shifts.'], bulletsAr: ['ساعدت المرضى في الرعاية اليومية والراحة.', 'قست العلامات الحيوية وكتبتها بشكل صحيح.', 'حافظت على الغرف نظيفة وآمنة.', 'دعمت الممرضين خلال المناوبات المزدحمة.'],
  ),
  JobCategory(
    id: 'education', labelEn: 'Teaching', labelAr: 'تعليم',
    summariesEn: ['Patient teacher who makes hard lessons feel easy and fun.', 'I love helping students grow. Clear plans, kind words, real results.', 'Teacher with strong classroom skills and a big heart for every student.'], summariesAr: ['معلم صبور يجعل الدروس الصعبة سهلة وممتعة.', 'أحب مساعدة الطلاب على النمو. خطط واضحة وكلمات لطيفة ونتائج حقيقية.', 'معلم بمهارات قوية في الصف وقلب كبير لكل طالب.'],
    skillsEn: ['Lesson planning', 'Classroom management', 'Patience', 'Online teaching', 'Grading', 'Communication', 'Creativity', 'Parent meetings', 'Exam preparation', 'Teamwork', 'Technology in class', 'Motivation'], skillsAr: ['تخطيط الدروس', 'إدارة الصف', 'الصبر', 'التعليم عبر الإنترنت', 'التصحيح', 'التواصل', 'الإبداع', 'اجتماعات الأهالي', 'التحضير للامتحانات', 'العمل الجماعي', 'التقنية في الصف', 'التحفيز'],
    bulletsEn: ['Planned and taught lessons every week.', 'Helped weak students catch up with extra support.', 'Spoke with parents about progress.', 'Made fun activities that students loved.'], bulletsAr: ['خططت ودرّست الدروس كل أسبوع.', 'ساعدت الطلاب الضعفاء على اللحاق بدعم إضافي.', 'تحدثت مع الأهالي عن التقدم.', 'صنعت أنشطة ممتعة أحبها الطلاب.'],
  ),
  JobCategory(
    id: 'food', labelEn: 'Food & Hotels', labelAr: 'طعام وفنادق',
    summariesEn: ['Fast and friendly waiter who makes guests smile and come back again.', 'Clean, quick kitchen helper who follows recipes and safety rules exactly.', 'Hospitality worker with a warm welcome and sharp attention to every detail.'], summariesAr: ['نادل سريع وودود يجعل الضيوف يبتسمون ويعودون مرة أخرى.', 'مساعد مطبخ نظيف وسريع يتبع الوصفات وقواعد السلامة بدقة.', 'عامل ضيافة بترحيب دافئ وانتباه حاد لكل تفصيل.'],
    skillsEn: ['Customer service', 'Food safety', 'Cash register', 'Teamwork', 'Speed', 'Cleaning', 'Coffee making', 'Table service', 'English basics', 'Patience', 'Stock rotation', 'Hygiene'], skillsAr: ['خدمة الزبائن', 'سلامة الغذاء', 'الكاشير', 'العمل الجماعي', 'السرعة', 'التنظيف', 'تحضير القهوة', 'خدمة الطاولات', 'أساسيات الإنجليزية', 'الصبر', 'تدوير المخزون', 'النظافة'],
    bulletsEn: ['Served guests quickly with a smile.', 'Kept the work area clean at all times.', 'Helped the team during rush hours.', 'Learned the full menu and daily specials.'], bulletsAr: ['خدمت الضيوف بسرعة وبابتسامة.', 'حافظت على منطقة العمل نظيفة في كل وقت.', 'ساعدت الفريق خلال ساعات الذروة.', 'تعلمت القائمة الكاملة وأطباق اليوم.'],
  ),
  JobCategory(
    id: 'driver', labelEn: 'Driver & Delivery', labelAr: 'سائق وتوصيل',
    summariesEn: ['Safe driver who knows the city well and always arrives on time.', 'Delivery driver with a clean record and a friendly face at every door.', 'Careful driver. I protect the car, the goods and the schedule.'], summariesAr: ['سائق آمن يعرف المدينة جيدا ويصل دائما في الوقت المناسب.', 'سائق توصيل بسجل نظيف ووجه ودود عند كل باب.', 'سائق حذر. أحمي السيارة والبضائع والجدول.'],
    skillsEn: ['Safe driving', 'City knowledge', 'GPS apps', 'Time management', 'Customer service', 'Cash handling', 'Vehicle care', 'Loading', 'Patience', 'Night driving', 'Route planning', 'Communication'], skillsAr: ['القيادة الآمنة', 'معرفة المدينة', 'تطبيقات GPS', 'إدارة الوقت', 'خدمة الزبائن', 'التعامل مع النقد', 'العناية بالسيارة', 'التحميل', 'الصبر', 'القيادة الليلية', 'تخطيط الطرق', 'التواصل'],
    bulletsEn: ['Delivered orders on time every day.', 'Kept the vehicle clean and checked it daily.', 'Planned the fastest routes in the city.', 'Handled cash and receipts correctly.'], bulletsAr: ['سلّمت الطلبات في وقتها كل يوم.', 'حافظت على السيارة نظيفة وفحصتها يوميا.', 'خططت أسرع الطرق في المدينة.', 'تعاملت مع النقد والإيصالات بشكل صحيح.'],
  ),
  JobCategory(
    id: 'trades', labelEn: 'Building & Trades', labelAr: 'بناء وحرف',
    summariesEn: ['Skilled worker with strong hands and pride in clean, safe work.', 'Electrician who finds faults fast and fixes them right the first time.', 'Hard worker who respects safety rules and finishes jobs on time.'], summariesAr: ['عامل ماهر بيدين قويتين وفخر بالعمل النظيف والآمن.', 'كهربائي يجد الأعطال بسرعة ويصلحها بشكل صحيح من أول مرة.', 'عامل مجتهد يحترم قواعد السلامة وينهي الأعمال في وقتها.'],
    skillsEn: ['Safety rules', 'Hand tools', 'Power tools', 'Reading plans', 'Teamwork', 'Physical strength', 'Problem solving', 'Wiring', 'Plumbing basics', 'Painting', 'Measuring', 'Time management'], skillsAr: ['قواعد السلامة', 'الأدوات اليدوية', 'الأدوات الكهربائية', 'قراءة المخططات', 'العمل الجماعي', 'القوة البدنية', 'حل المشاكل', 'التمديدات الكهربائية', 'أساسيات السباكة', 'الدهان', 'القياس', 'إدارة الوقت'],
    bulletsEn: ['Finished jobs on time with the team.', 'Followed safety rules every day.', 'Kept tools and the site clean.', 'Fixed faults quickly and correctly.'], bulletsAr: ['أنهيت الأعمال في وقتها مع الفريق.', 'اتبعت قواعد السلامة كل يوم.', 'حافظت على الأدوات والموقع نظيفة.', 'أصلحت الأعطال بسرعة وبشكل صحيح.'],
  ),
  JobCategory(
    id: 'marketing', labelEn: 'Design & Marketing', labelAr: 'تصميم وتسويق',
    summariesEn: ['Creative marketer who turns followers into customers with honest, fun content.', 'Designer with a clean eye. Simple, beautiful work that people remember.', 'Social media specialist who plans, posts and grows accounts step by step.'], summariesAr: ['مسوّق مبدع يحوّل المتابعين إلى زبائن بمحتوى صادق وممتع.', 'مصمم بعين نظيفة. عمل بسيط وجميل يتذكره الناس.', 'أخصائي وسائل تواصل يخطط وينشر وينمي الحسابات خطوة بخطوة.'],
    skillsEn: ['Social media', 'Canva', 'Photoshop', 'Content writing', 'Video editing', 'Ads', 'Analytics', 'Creativity', 'Communication', 'Branding', 'Photography', 'Planning'], skillsAr: ['وسائل التواصل', 'Canva', 'Photoshop', 'كتابة المحتوى', 'تحرير الفيديو', 'الإعلانات', 'التحليلات', 'الإبداع', 'التواصل', 'الهوية البصرية', 'التصوير', 'التخطيط'],
    bulletsEn: ['Planned and posted content every week.', 'Grew followers with useful, fun posts.', 'Designed posts, stories and ads.', 'Checked results and improved each month.'], bulletsAr: ['خططت ونشرت المحتوى كل أسبوع.', 'نميت المتابعين بمنشورات مفيدة وممتعة.', 'صممت المنشورات والقصص والإعلانات.', 'فحصت النتائج وحسّنت كل شهر.'],
  ),
  JobCategory(
    id: 'other', labelEn: 'Other Job', labelAr: 'عمل آخر',
    summariesEn: ['Hard-working and honest. I learn fast and I do my best every day.', 'Reliable worker with a positive attitude and strong teamwork.', 'I take pride in good work, on time, with a smile.'], summariesAr: ['مجتهد وصادق. أتعلم بسرعة وأبذل قصارى جهدي كل يوم.', 'عامل موثوق بموقف إيجابي وعمل جماعي قوي.', 'أفتخر بالعمل الجيد، في وقته، وبابتسامة.'],
    skillsEn: ['Teamwork', 'Communication', 'Patience', 'Fast learning', 'Time management', 'Customer service', 'Computer basics', 'English basics', 'Problem solving', 'Reliability', 'Organization', 'Flexibility'], skillsAr: ['العمل الجماعي', 'التواصل', 'الصبر', 'التعلم السريع', 'إدارة الوقت', 'خدمة الزبائن', 'أساسيات الحاسوب', 'أساسيات الإنجليزية', 'حل المشاكل', 'الموثوقية', 'التنظيم', 'المرونة'],
    bulletsEn: ['Worked well with the team every day.', 'Learned new tasks quickly.', 'Kept my work area clean and organized.', 'Helped customers with a smile.'], bulletsAr: ['عملت بشكل جيد مع الفريق كل يوم.', 'تعلمت مهام جديدة بسرعة.', 'حافظت على منطقة عملي نظيفة ومنظمة.', 'ساعدت الزبائن بابتسامة.'],
  ),
];

JobCategory categoryById(String id) => jobCategories.firstWhere(
      (c) => c.id == id,
      orElse: () => jobCategories.last,
    );

/// One ATS checklist item: pass/fail, simple words, and which wizard step
/// fixes it.
class AtsItem {
  const AtsItem({
    required this.key,
    required this.pass,
    required this.step,
    required this.weight,
  });

  /// Strings key prefix: the key is the pass text, key+Fix is the fix text.
  final String key;
  final bool pass;

  /// Wizard step index that fixes this item.
  final int step;
  final int weight;
}

/// The ATS score (0-100) and its checklist. Pure and testable: the same
/// resume always gets the same score, on screen and in tests.
class AtsReport {
  const AtsReport(this.score, this.items);

  final int score;
  final List<AtsItem> items;

  List<AtsItem> get failed => items.where((i) => !i.pass).toList();
}

// Wizard step indexes (shared by the wizard and the ATS fix buttons).
const int stepName = 0;
const int stepJob = 1;
const int stepCategory = 2;
const int stepContact = 3;
const int stepSummary = 4;
const int stepExperience = 5;
const int stepEducation = 6;
const int stepSkills = 7;
const int stepLanguages = 8;
const int stepTemplate = 9;
const int stepAts = 10;
const int stepPreview = 11;
const int wizardSteps = 12;

AtsReport atsReport(Resume r) {
  final emailOk =
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(r.email.trim());
  final phoneDigits = r.phone.replaceAll(RegExp(r'[^0-9]'), '');
  final cat = categoryById(r.categoryId);
  final haystack =
      '${r.summary} ${r.skills.join(' ')} ${r.jobs.map((j) => j.details).join(' ')}'
          .toLowerCase();
  final keywordHits = cat.skillsEn
      .where((s) => haystack.contains(s.toLowerCase()))
      .length;
  final keywordHitsAr =
      cat.skillsAr.where((s) => haystack.contains(s)).length;
  final hasDates = r.jobs.isEmpty ||
      r.jobs.every((j) => RegExp(r'^[0-9]{4}$').hasMatch(j.fromYear.trim()));
  final words = haystack.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

  final items = <AtsItem>[
    AtsItem(key: 'atsName', pass: r.name.trim().length >= 3, step: stepName, weight: 10),
    AtsItem(key: 'atsJob', pass: r.jobTitle.trim().length >= 3, step: stepJob, weight: 10),
    AtsItem(key: 'atsEmail', pass: emailOk, step: stepContact, weight: 12),
    AtsItem(key: 'atsPhone', pass: phoneDigits.length >= 7, step: stepContact, weight: 10),
    AtsItem(key: 'atsSummary', pass: r.summary.trim().length >= 40, step: stepSummary, weight: 12),
    AtsItem(
        key: 'atsExp',
        pass: r.jobs.any((j) => j.title.trim().isNotEmpty),
        step: stepExperience,
        weight: 14),
    AtsItem(
        key: 'atsEdu',
        pass: r.education.any((e) => e.school.trim().isNotEmpty || e.degree.trim().isNotEmpty),
        step: stepEducation,
        weight: 8),
    AtsItem(key: 'atsSkills', pass: r.skills.length >= 5, step: stepSkills, weight: 12),
    AtsItem(
        key: 'atsKeywords',
        pass: keywordHits + keywordHitsAr >= 3,
        step: stepSkills,
        weight: 7),
    AtsItem(key: 'atsDates', pass: hasDates && r.jobs.isNotEmpty, step: stepExperience, weight: 3),
    AtsItem(key: 'atsLength', pass: words >= 40 && words <= 700, step: stepSummary, weight: 2),
  ];
  final score = items.where((i) => i.pass).fold(0, (a, i) => a + i.weight);
  return AtsReport(score, items);
}
