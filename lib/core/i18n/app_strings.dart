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

  /// Fallback — English strings hardcoded in case the API is unreachable.
  static final AppStrings fallback = AppStrings(
    langCode: 'en',
    isRtl: false,
    strings: const {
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
  /// Falls back to the raw key if not found (helps debugging).
  /// Optional params: t('greeting', {'name': 'Ali'}) — replaces {name} in value.
  String t(String key, [Map<String, String>? params]) {
    var value = _strings[key] ?? key;
    if (params != null && params.isNotEmpty) {
      for (final entry in params.entries) {
        value = value.replaceAll('{${entry.key}}', entry.value);
      }
    }
    return value;
  }

  /// Shorthand for template with params.
  /// Usage: strings.tp('greeting', {'name': 'Ali'}) — 'Hello {name}'
  String tp(String key, Map<String, String> params) {
    var value = _strings[key] ?? key;
    for (final entry in params.entries) {
      value = value.replaceAll('{${entry.key}}', entry.value);
    }
    return value;
  }

  /// Check if a translation exists.
  bool has(String key) => _strings.containsKey(key);

  /// Get all keys (for debug).
  List<String> get keys => _strings.keys.toList();
}
