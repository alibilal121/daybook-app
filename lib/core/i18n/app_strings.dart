import 'package:flutter/foundation.dart';

/// Global set of every key the app has asked for but the server didn't
/// return. Populated only in debug builds. Cleared on hot restart.
/// Use this to find translation gaps — the list at the end of a session
/// is exactly what needs to be added server-side.
final Set<String> kMissingI18nKeys = <String>{};

/// Holds all translation strings for the current locale.
/// Loaded once from the backend when the app starts or the locale changes.
class AppStrings {
  final Map<String, String> _strings;
  final String langCode;
  final bool isRtl;

  AppStrings({
    required Map<String, String> strings,
    required this.langCode,
    required this.isRtl,
  }) : _strings = strings;

  /// Fallback for [code] — used before the server strings arrive, so the very
  /// first frame is already in the right language and direction.
  static AppStrings fallbackFor(String? code) =>
      code == 'ar' ? fallbackAr : fallbackEn;

  /// Default fallback: Arabic (the app default), with the nav labels that
  /// split Language learning from School.
  static final AppStrings fallback = fallbackAr;

  static final AppStrings fallbackAr = AppStrings(
    langCode: 'ar',
    isRtl: true,
    strings: const {
      'auth.login': 'تسجيل الدخول',
      'auth.register': 'إنشاء حساب',
      'auth.logout': 'تسجيل الخروج',
      'nav.learn': 'تعلّم',
      'nav.practice': 'تدرّب',
      'nav.profile': 'الملف الشخصي',
      'nav.home': 'الرئيسية',
      'nav.chat': 'المحادثات',
      'nav.settings': 'الإعدادات',
      'nav.school': 'المدرسة',
      'nav.coherent.languages': 'اللغات',
      'nav.marketplace': 'المتجر',
      'nav.myBooksFiles': 'كتبي وملفاتي',
      'nav.learning': 'اللغات',
      'nav.languageLearning': 'تعلّم اللغات',
      'nav.courses': 'الدورات',
      'nav.subjects': 'المواد',
      'nav.schoolReview': 'مراجعة المدرسة',
      'nav.wordReview': 'مراجعة الكلمات',
      'nav.schoolGroup': 'المدرسة',
      'nav.languagePractice': 'تدريب اللغة',
      'common.loading': 'جارٍ التحميل…',
      'common.save': 'حفظ',
      'common.cancel': 'إلغاء',
      'common.back': 'رجوع',
      'common.next': 'التالي',
      'common.done': 'تم',
      'common.retry': 'حاول مرة أخرى',
      'course.unitLabel': 'الوحدة',
      'auto.start': 'يبدأ',
      'game.xp': 'نقاط الخبرة',
    },
  );

  /// English fallback — hardcoded in case the API is unreachable.
  static final AppStrings fallbackEn = AppStrings(
    langCode: 'en',
    isRtl: false,
    strings: const {
      'nav.home': 'Home',
      'nav.languageLearning': 'Language learning',
      'nav.courses': 'Courses',
      'nav.subjects': 'Subjects',
      'nav.schoolReview': 'School review',
      'nav.wordReview': 'Word review',
      'nav.schoolGroup': 'School',
      'nav.languagePractice': 'Language practice',
      'auth.login': 'Login',
      'auth.register': 'Register',
      'auth.logout': 'Log out',
      'nav.learn': 'Learn',
      'nav.practice': 'Practice',
      'nav.profile': 'Profile',
      'common.loading': 'Loading…',
      'common.save': 'Save',
      'common.cancel': 'Cancel',
      'common.back': 'Back',
      'common.next': 'Next',
      'common.done': 'Done',
      'common.retry': 'Try again',
      'course.unitLabel': 'Unit',
      'auto.start': 'Start',
      'game.xp': 'XP',
    },
  );

  /// Get a translated string by key.
  ///
  /// Falls back to the raw key if not found — and, in debug builds, logs
  /// the miss once so translation gaps are visible during development.
  /// All misses for the session are collected in [kMissingI18nKeys].
  String t(String key, [Map<String, String>? params]) {
    final value = _strings[key] ??
        _storyTranslations[langCode == 'ar' ? 'ar' : 'en']?[key] ??
        _navTranslations[langCode == 'ar' ? 'ar' : 'en']?[key];
    if (value == null) {
      assert(() {
        if (kMissingI18nKeys.add(key)) {
          debugPrint('[i18n MISSING] $key ($langCode)');
        }
        return true;
      }());
      return key;
    }
    if (params == null || params.isEmpty) return value;
    var out = value;
    for (final entry in params.entries) {
      out = out.replaceAll('{${entry.key}}', entry.value);
    }
    return out;
  }

  /// Shorthand for a template with params.
  String tp(String key, Map<String, String> params) => t(key, params);

  /// Check if a translation exists.
  bool has(String key) =>
      _strings.containsKey(key) ||
      (_storyTranslations[langCode == 'ar' ? 'ar' : 'en']?.containsKey(key) ??
          false) ||
      (_navTranslations[langCode == 'ar' ? 'ar' : 'en']?.containsKey(key) ??
          false);

  /// Get all keys (for debug).
  List<String> get keys => _strings.keys.toList();
}

/// Local fallback for story UI keys not yet published by the i18n service.
/// Server translations retain priority over these values.
const Map<String, Map<String, String>> _storyTranslations = {
  'en': {
    'stories.completed': 'Story completed',
    'stories.saved': 'Your reading progress is saved.',
    'stories.backUnit': 'Back to the unit',
    'stories.finishReading': 'Finished reading?',
    'stories.check': 'A quick reading check',
    'stories.complete': 'Complete the story',
    'stories.reread': 'Read again',
    'stories.saving': 'Saving…',
    'stories.checkAgain':
        'One or more answers need another look. Read the story again and try once more.',
    'stories.saveError': 'Your progress could not be saved. Please try again.',
    'stories.unlock': 'Finish earlier units',
    'stories.unlockBody':
        'This story opens when the units before it are complete.',
  },
  'ar': {
    'stories.completed': 'اكتملت القصة',
    'stories.saved': 'تم حفظ تقدمك في القراءة.',
    'stories.backUnit': 'العودة إلى الوحدة',
    'stories.finishReading': 'هل أنهيت القراءة؟',
    'stories.check': 'اختبار قراءة سريع',
    'stories.complete': 'أنهِ القصة',
    'stories.reread': 'اقرأ مجددًا',
    'stories.saving': 'جارٍ الحفظ…',
    'stories.checkAgain':
        'إجابة أو أكثر تحتاج إلى مراجعة. اقرأ القصة مجددًا وحاول مرة أخرى.',
    'stories.saveError': 'تعذر حفظ تقدمك. حاول مرة أخرى.',
    'stories.unlock': 'أكمل الوحدات السابقة',
    'stories.unlockBody': 'تُفتح هذه القصة عند إكمال الوحدات التي قبلها.',
  },
};

/// Navigation fallback translations when the server is missing newer keys.
const Map<String, Map<String, String>> _navTranslations = {
  'en': {
    'nav.coherent.account': "Account",
    'nav.coherent.achievements': "Achievements",
    'nav.coherent.adventure': "Adventure",
    'nav.coherent.adventureQuests': "Adventure quests",
    'nav.coherent.challenges': "Challenges",
    'nav.coherent.community': "Community",
    'nav.coherent.courses': "Courses",
    'nav.coherent.dailyQuests': "Daily tasks",
    'nav.coherent.exercises': "Exercises",
    'nav.coherent.feed': "Feed",
    'nav.coherent.finances': "Finances",
    'nav.coherent.friends': "Friends",
    'nav.coherent.health': "Health",
    'nav.coherent.home': "Home",
    'nav.coherent.inventory': "Backpack",
    'nav.coherent.languages': "Languages",
    'nav.coherent.leaderboard': "Rankings",
    'nav.coherent.lessonReview': "Lesson review",
    'nav.coherent.library': "Library",
    'nav.coherent.life': "Daily life",
    'nav.coherent.listening': "Listening",
    'nav.coherent.mastery': "Subject mastery",
    'nav.coherent.matching': "Matching",
    'nav.coherent.messages': "Messages",
    'nav.coherent.passport': "Travel passport",
    'nav.coherent.people': "Social",
    'nav.coherent.play': "Games",
    'nav.coherent.practiceExams': "Practice exams",
    'nav.coherent.progress': "Progress",
    'nav.coherent.radio': "Radio",
    'nav.coherent.roleplay': "Roleplay scenarios",
    'nav.coherent.school': "School",
    'nav.coherent.settings': "Settings",
    'nav.coherent.shop': "Shop",
    'nav.coherent.speaking': "Speaking",
    'nav.coherent.stories': "Stories",
    'nav.coherent.subjects': "Subjects",
    'nav.coherent.vocabulary': "Vocabulary",
    'nav.coherent.wordReview': "Word review",
    'nav.coherent.work': "Work",
    'nav.marketplace': "Marketplace",
    'nav.myBooksFiles': "Mybooksfiles",
    'nav.pro': "Erydu Pro",
  },
  'ar': {
    'nav.coherent.account': "الحساب",
    'nav.coherent.achievements': "الإنجازات",
    'nav.coherent.adventure': "المغامرة",
    'nav.coherent.adventureQuests': "مهام المغامرة",
    'nav.coherent.challenges': "التحديات",
    'nav.coherent.community': "المجتمع",
    'nav.coherent.courses': "الدورات",
    'nav.coherent.dailyQuests': "المهام اليومية",
    'nav.coherent.exercises': "التمارين",
    'nav.coherent.feed': "آخر النشاطات",
    'nav.coherent.finances': "المالية",
    'nav.coherent.friends': "الأصدقاء",
    'nav.coherent.health': "الصحة",
    'nav.coherent.home': "الرئيسية",
    'nav.coherent.inventory': "حقيبة الأدوات",
    'nav.coherent.languages': "اللغات",
    'nav.coherent.leaderboard': "التصنيفات",
    'nav.coherent.lessonReview': "مراجعة الدروس",
    'nav.coherent.library': "المكتبة",
    'nav.coherent.life': "الحياة اليومية",
    'nav.coherent.listening': "الاستماع",
    'nav.coherent.mastery': "إتقان المواد",
    'nav.coherent.matching': "المطابقة",
    'nav.coherent.messages': "الرسائل",
    'nav.coherent.passport': "جواز السفر",
    'nav.coherent.people': "التواصل الاجتماعي",
    'nav.coherent.play': "الألعاب",
    'nav.coherent.practiceExams': "الامتحانات التجريبية",
    'nav.coherent.progress': "التقدّم",
    'nav.coherent.radio': "الراديو",
    'nav.coherent.roleplay': "تمثيل الأدوار",
    'nav.coherent.school': "المدرسة",
    'nav.coherent.settings': "الإعدادات",
    'nav.coherent.shop': "المتجر",
    'nav.coherent.speaking': "المحادثة",
    'nav.coherent.stories': "القصص",
    'nav.coherent.subjects': "المواد الدراسية",
    'nav.coherent.vocabulary': "المفردات",
    'nav.coherent.wordReview': "مراجعة الكلمات",
    'nav.coherent.work': "العمل",
    'nav.marketplace': "المتجر",
    'nav.myBooksFiles': "كتبي وملفاتي",
    'nav.pro': "إريدو برو",
  },
};
