import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/i18n/app_strings.dart';
import '../core/i18n/language.dart';

class LocaleProvider extends ChangeNotifier {
  static const _prefsKey = 'ui_locale_code';

  final ApiClient api;
  final SharedPreferences prefs;

  LocaleProvider(this.api, this.prefs);

  List<Language> _languages = [Language.defaultLanguage];
  Language _current = Language.defaultLanguage;
  AppStrings _strings = AppStrings.fallback;
  bool _loading = true;

  List<Language> get languages => _languages;
  Language get current => _current;
  AppStrings get strings => _strings;
  bool get loading => _loading;
  Locale get locale => Locale(_current.code);
  bool get isRtl => _current.isRtl;

  /// Called once at app startup.
  Future<void> init() async {
    try {
      // Load available languages from backend
      final langRes = await api.get('/i18n/languages');
      _languages = (langRes.data as List)
          .map((j) => Language.fromJson(j as Map<String, dynamic>))
          .toList();

      if (_languages.isEmpty) {
        _languages = [Language.defaultLanguage];
      }

      // Read saved preference
      final saved = prefs.getString(_prefsKey);
      Language? target;
      if (saved != null) {
        try {
          target = _languages.firstWhere((l) => l.code == saved);
        } catch (_) {}
      }

      // Fallback to default language
      target ??= _languages.firstWhere(
        (l) => l.isDefault,
        orElse: () => _languages.first,
      );

      _current = target;
      await _loadStrings();
    } catch (e) {
      debugPrint('LocaleProvider init error: $e');
      _strings = AppStrings.fallback;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Change language and reload strings.
  Future<void> setLanguage(String code) async {
    if (code == _current.code) return;

    try {
      final target = _languages.firstWhere((l) => l.code == code);
      _current = target;
      _loading = true;
      notifyListeners();

      await prefs.setString(_prefsKey, code);
      await _loadStrings();
    } catch (e) {
      debugPrint('setLanguage error: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadStrings() async {
    try {
      final res = await api.get('/i18n/translations/${_current.code}');
      final map = Map<String, String>.from(res.data as Map);
      _strings = AppStrings(
        strings: map,
        langCode: _current.code,
        isRtl: _current.isRtl,
      );
      debugPrint('✅ Loaded ${map.length} strings for ${_current.code}');
    } catch (e) {
      debugPrint('loadStrings error: $e');
      _strings = AppStrings.fallback;
    }
  }

  /// Force-refresh strings from server.
  Future<void> reload() async {
    await _loadStrings();
    notifyListeners();
  }
}
