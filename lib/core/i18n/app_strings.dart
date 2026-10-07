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
      code == 'ar' ? fallbackAr : (code == 'en' ? fallbackEn : fallbackAr);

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
    },
  );

  /// Get a translated string by key.
  ///
  /// Falls back to the raw key if not found — and, in debug builds, logs
  /// the miss once so translation gaps are visible during development.
  /// All misses for the session are collected in [kMissingI18nKeys].
  String t(String key, [Map<String, String>? params]) {
    final value = _strings[key];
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
  bool has(String key) => _strings.containsKey(key);

  /// Get all keys (for debug).
  List<String> get keys => _strings.keys.toList();
}
