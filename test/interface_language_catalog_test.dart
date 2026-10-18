import 'dart:convert';
import 'dart:io';
import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/i18n/app_strings.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> dictionary(String code, String raw) =>
    jsonDecode(raw) as Map<String, dynamic>;

Future<(LocaleProvider, SharedPreferences)> offlineLanguage(
    String language) async {
  SharedPreferences.setMockInitialValues({'ui_locale_code': language});
  final prefs = await SharedPreferences.getInstance();
  final api = ApiClient(prefs);
  api.dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) => handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: 'Offline i18n test',
        ),
      ),
    ),
  );
  final locale = LocaleProvider(api, prefs);
  await locale.init();
  return (locale, prefs);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled English/Arabic dictionaries have matching keys and variables',
      () async {
    final en =
        dictionary('en', await rootBundle.loadString('assets/i18n/en.json'));
    final ar =
        dictionary('ar', await rootBundle.loadString('assets/i18n/ar.json'));
    expect(en.length, greaterThan(4500));
    expect(ar.length, greaterThan(4500));
    final re = RegExp(r'\{([A-Za-z_][A-Za-z0-9_]*)\}');
    List<String> variables(String s) =>
        re.allMatches(s).map((m) => m.group(1)!).toSet().toList()..sort();

    for (final entry in en.entries) {
      final key = entry.key;
      expect(ar.containsKey(key), true, reason: 'Missing Arabic key: $key');
      expect(entry.value.toString().trim(), isNotEmpty, reason: key);
      expect(ar[key].toString().trim(), isNotEmpty, reason: key);
      expect(variables(entry.value.toString()), variables(ar[key].toString()),
          reason: 'Broken placeholder: $key');
    }
    for (final key in [
      'nav.home',
      'common.retry',
      'nav.learn',
      'settings.language'
    ]) {
      expect(ar[key].toString(), contains(RegExp(r'[\u0600-\u06FF]')));
      expect(en[key], isNot(ar[key]));
    }
  });

  test('every statically referenced Flutter interface key is bundled',
      () async {
    final en =
        dictionary('en', await rootBundle.loadString('assets/i18n/en.json'));
    final ar =
        dictionary('ar', await rootBundle.loadString('assets/i18n/ar.json'));
    final patterns = [
      RegExp(r'''\.t\(\s*['"]([^'"]+)['"]'''),
      RegExp(r'''dayTr\(\s*[^,]+,\s*['"]([^'"]+)['"]'''),
      RegExp(r'''_tx\(\s*[^,]+,\s*['"]([^'"]+)['"]'''),
    ];
    final used = <String>{};
    for (final entry in Directory('lib').listSync(recursive: true)) {
      if (entry is! File || !entry.path.endsWith('.dart')) continue;
      final source = entry.readAsStringSync();
      for (final pattern in patterns) {
        for (final match in pattern.allMatches(source)) {
          used.add(match.group(1)!);
        }
      }
    }
    expect(used.length, greaterThan(1000));
    final missing = used
        .where((key) => !en.containsKey(key) || !ar.containsKey(key))
        .toList()
      ..sort();
    expect(missing, isEmpty,
        reason: 'Every interface key must be in both catalogs.');
  });

  test('first Arabic start is translated and RTL even without internet',
      () async {
    final (locale, _) = await offlineLanguage('ar');
    expect(locale.locale.languageCode, 'ar');
    expect(locale.isRtl, true);
    expect(locale.strings.keys.length, greaterThan(4500));
    expect(locale.strings.t('common.retry'), 'حاول مرة أخرى');
    expect(locale.languages.any((l) => l.code == 'en'), true);
  });

  test('saved English starts in LTR with no network or cached dictionary',
      () async {
    final (locale, _) = await offlineLanguage('en');
    expect(locale.locale.languageCode, 'en');
    expect(locale.isRtl, false);
    expect(locale.strings.keys.length, greaterThan(4500));
    expect(locale.strings.t('common.retry'), 'Try again');
    expect(locale.strings.t('nav.home'), 'Home');
  });

  test(
      'switching Arabic to English offline uses English strings and saves choice',
      () async {
    final (locale, prefs) = await offlineLanguage('ar');
    await locale.setLanguage('en');
    expect(locale.locale.languageCode, 'en');
    expect(locale.strings.langCode, 'en');
    expect(locale.isRtl, false);
    expect(locale.strings.t('nav.home'), 'Home');
    expect(prefs.getString('ui_locale_code'), 'en');
    await locale.setLanguage('ar');
    expect(locale.strings.t('nav.home'), 'الرئيسية');
  });

  test('fallback translations are discoverable before loading a catalog', () {
    for (final code in ['ar', 'en']) {
      final strings = AppStrings.fallbackFor(code);
      expect(strings.has('nav.home'), true);
      expect(strings.has('stories.completed'), true);
      expect(strings.t('stories.completed'), isNot('stories.completed'));
      expect(strings.has('missing.audit.key'), false);
    }
  });

  test('other interface languages fall back to English, never Arabic', () {
    final strings = AppStrings.fallbackFor('fr');
    expect(strings.langCode, 'en');
    expect(strings.isRtl, false);
  });
}
