import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/providers/locale_provider.dart';

/// With no internet and nothing saved, texts come from the dictionaries bundled in
/// the app, never from raw keys (raw keys make labels longer and break layouts).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<LocaleProvider> start(String? code) async {
    SharedPreferences.setMockInitialValues({if (code != null) 'ui_locale_code': code});
    final prefs = await SharedPreferences.getInstance();
    final api = ApiClient(prefs)..isOnline = () => false;
    final provider = LocaleProvider(api, prefs);
    await provider.init();
    return provider;
  }

  final arabic = RegExp('[؀-ۿ]');

  test('Arabic offline first start shows Arabic texts, not keys', () async {
    final p = await start('ar');
    for (final key in ['nav.home', 'nav.chat', 'auth.login', 'common.save']) {
      final v = p.strings.t(key);
      expect(v, isNot(key), reason: '$key must not fall back to the raw key');
      expect(arabic.hasMatch(v), isTrue, reason: '$key should be Arabic, got "$v"');
    }
    expect(p.isRtl, isTrue);
  });

  test('English offline first start shows English texts, not keys', () async {
    final p = await start('en');
    expect(p.strings.t('nav.home'), isNot('nav.home'));
    expect(p.strings.t('auth.login'), isNot('auth.login'));
  });

  test('default (nothing chosen) is Arabic with real texts', () async {
    final p = await start(null);
    expect(arabic.hasMatch(p.strings.t('nav.home')), isTrue);
  });
}
