class Language {
  final String code;
  final String name;
  final String nativeName;
  final String flag;
  final String direction;
  final bool isDefault;

  Language({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.flag,
    required this.direction,
    required this.isDefault,
  });

  bool get isRtl => direction == 'rtl';

  factory Language.fromJson(Map<String, dynamic> j) => Language(
        code: j['code']?.toString() ?? 'en',
        name: j['name']?.toString() ?? '',
        nativeName: j['nativeName']?.toString() ?? '',
        flag: j['flag']?.toString() ?? '🌐',
        direction: j['direction']?.toString() ?? 'ltr',
        isDefault: j['isDefault'] == true,
      );

  /// Arabic is the app default (the app is built mainly for Iraqi learners);
  /// English is the second language. Matches the web app's boot language.
  static final defaultLanguage = Language(
    code: 'ar',
    name: 'Arabic',
    nativeName: 'العربية',
    flag: '🇮🇶',
    direction: 'rtl',
    isDefault: true,
  );

  static final english = Language(
    code: 'en',
    name: 'English',
    nativeName: 'English',
    flag: '🇬🇧',
    direction: 'ltr',
    isDefault: false,
  );
}
