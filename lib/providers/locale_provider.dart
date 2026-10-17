import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/i18n/app_strings.dart';
import '../core/i18n/language.dart';

class LocaleProvider extends ChangeNotifier {
  static const _prefsKey = 'ui_locale_code';
  static const _cachePrefix = 'i18n_cache_v7_';

  final ApiClient api;
  final SharedPreferences prefs;

  LocaleProvider(this.api, this.prefs);

  List<Language> _languages = [Language.defaultLanguage, Language.english];
  Language _current = Language.defaultLanguage;
  AppStrings _strings = AppStrings.fallbackAr;
  bool _loading = true;

  List<Language> get languages => _languages;
  Language get current => _current;
  AppStrings get strings => _strings;
  bool get loading => _loading;
  Locale get locale => Locale(_current.code);
  bool get isRtl => _current.isRtl;

  String _cacheKey(String code) => '$_cachePrefix$code';

  /// Called once at app startup.
  Future<void> init() async {
    try {
      final saved = prefs.getString(_prefsKey);

      // Apply the saved interface locale before network access. A complete
      // Arabic/English catalog ships with the app, so first launch or an
      // offline boot does not expose translation keys. Never use the opposite
      // language's previous screen while switching.
      if (saved == 'en') {
        _current = Language.english;
      } else if (saved != null && saved != 'ar') {
        final placeholder = Language(
          code: saved,
          name: saved,
          nativeName: saved,
          flag: '🌐',
          direction: saved == 'ku' || saved == 'fa' ? 'rtl' : 'ltr',
          isDefault: false,
        );
        _current = placeholder;
        _languages = [..._languages, placeholder];
      }
      await _showAvailableStrings(_current.code);
      _loading = false;
      notifyListeners();

      // Step 2 — fetch languages from backend
      final langRes = await api.get('/i18n/languages');
      _languages = (langRes.data as List)
          .map((j) => Language.fromJson(j as Map<String, dynamic>))
          .toList();
      if (_languages.isEmpty) _languages = [Language.defaultLanguage];

      Language? target;
      if (saved != null) {
        try {
          target = _languages.firstWhere((l) => l.code == saved);
        } catch (_) {}
      }
      // No saved choice: Arabic first, English second, then the server default.
      for (final code in const ['ar', 'en']) {
        if (target != null) break;
        for (final l in _languages) {
          if (l.code == code) {
            target = l;
            break;
          }
        }
      }
      target ??= _languages.firstWhere(
        (l) => l.isDefault,
        orElse: () => _languages.first,
      );
      _current = target;

      // Step 3 — fetch fresh strings from network
      await _loadStrings();
    } catch (e) {
      debugPrint('LocaleProvider init error: $e');
      if (_strings.keys.isEmpty) {
        _strings = AppStrings.fallbackFor(_current.code);
      }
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
      await _showAvailableStrings(code);

      await prefs.setString(_prefsKey, code);
      await _loadStrings();
    } catch (e) {
      debugPrint('setLanguage error: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Map<String, String>?> _readBundled(String code) async {
    // Fully translated catalogs ship for Arabic/English. French is only
    // partially translated on the server and uses an English safety fallback
    // for missing keys, not an Arabic dictionary under an LTR locale.
    final bundledCode = code == 'ar' ? 'ar' : 'en';
    try {
      final raw = await rootBundle.loadString('assets/i18n/$bundledCode.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((key, value) => MapEntry(key, value.toString()));
    } catch (e) {
      debugPrint('i18n bundle load error for $bundledCode: $e');
      return null;
    }
  }

  Future<void> _showAvailableStrings(String code) async {
    final bundled = await _readBundled(code);
    final cached = _readCache(code);
    if (_current.code != code) return; // Rapid locale switches.
    final map = <String, String>{
      ...?bundled,
      ...?cached,
    };
    _strings = map.isEmpty
        ? AppStrings.fallbackFor(code)
        : AppStrings(strings: map, langCode: code, isRtl: _current.isRtl);
    _loading = false;
    notifyListeners();
  }

  Map<String, String>? _readCache(String code) {
    try {
      final raw = prefs.getString(_cacheKey(code));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (e) {
      debugPrint('i18n cache read error for $code: $e');
      return null;
    }
  }

  Future<void> _writeCache(String code, Map<String, String> map) async {
    try {
      await prefs.setString(_cacheKey(code), jsonEncode(map));
    } catch (e) {
      debugPrint('i18n cache write error for $code: $e');
    }
  }

  Future<void> _loadStrings() async {
    final code = _current.code;
    try {
      final res = await api.get('/i18n/translations/$code');
      final map = Map<String, String>.from(res.data as Map);
      if (map.isEmpty || _current.code != code) return;
      // The server may lag behind the versioned bundle for newly introduced
      // labels. Merge only within the requested interface language.
      final bundled = await _readBundled(code);
      if (_current.code != code) return;
      _strings = AppStrings(
        strings: {...?bundled, ...map},
        langCode: code,
        isRtl: _current.isRtl,
      );
      await _writeCache(code, map);
      debugPrint('✅ Loaded ${map.length} strings for $code (cached)');
    } catch (e) {
      debugPrint('loadStrings error for $code: $e');
      // Keep the cached/bundled strings for THIS locale on a network failure.
      if (_current.code == code && _strings.langCode != code) {
        await _showAvailableStrings(code);
      }
    }
  }

  Future<void> reload() async {
    await _loadStrings();
    notifyListeners();
  }
}
