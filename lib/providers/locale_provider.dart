import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/i18n/app_strings.dart';
import '../core/i18n/language.dart';

class LocaleProvider extends ChangeNotifier {
  static const _prefsKey = 'ui_locale_code';
  static const _cachePrefix = 'i18n_cache_v6_';

  final ApiClient api;
  final SharedPreferences prefs;

  LocaleProvider(this.api, this.prefs);

  List<Language> _languages = [Language.defaultLanguage];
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

  // ── Built-in dictionaries ──────────────────────────────────────────
  // Full Arabic and English texts ship inside the app (assets/i18n), so a screen
  // never falls back to raw keys when the saved server copy is missing offline
  // (first start without internet, after an update, or a key the server lacks).
  Map<String, String> _bundledAr = const {};
  Map<String, String> _bundledEn = const {};

  Future<void> _loadBundled() async {
    Future<Map<String, String>> read(String file) async {
      try {
        final raw = await rootBundle.loadString('assets/i18n/$file.json');
        return (jsonDecode(raw) as Map<String, dynamic>).map((k, v) => MapEntry(k, v.toString()));
      } catch (e) {
        debugPrint('bundled i18n $file: $e');
        return const {};
      }
    }

    _bundledAr = await read('ar');
    _bundledEn = await read('en');
  }

  /// Built-in texts for [code]: Arabic for 'ar', English for every other language.
  /// The small fallback maps (menu words) win over the bundled files.
  Map<String, String> _base(String code) {
    final out = <String, String>{...(code == 'ar' ? _bundledAr : _bundledEn)};
    if (code == 'ar' || code == 'en') {
      final f = AppStrings.fallbackFor(code);
      for (final k in f.keys) {
        out[k] = f.t(k);
      }
    }
    return out;
  }

  /// Server (or saved) texts on top of the built-in ones.
  AppStrings _build(String code, Map<String, String> over, bool rtl) =>
      AppStrings(strings: {..._base(code), ...over}, langCode: code, isRtl: rtl);

  /// Called once at app startup.
  Future<void> init() async {
    try {
      await _loadBundled();
      final saved = prefs.getString(_prefsKey);

      // Step 0 — the very first frame is already in the right language and
      // direction (Arabic by default), so nothing flashes or flips later.
      if (saved == null || saved == 'ar' || saved == 'en') {
        final code = saved ?? 'ar';
        _strings = _build(code, const {}, code == 'ar');
        if (saved == 'en') _current = Language.english;
      }

      // Step 1 — instant cold-start from cache if available
      if (saved != null) {
        final cached = _readCache(saved);
        if (cached != null && cached.isNotEmpty) {
          final savedIsRtl = saved == 'ar' || saved == 'ku';
          _strings = _build(saved, cached, savedIsRtl);
          // Keep `_current`/`_languages` in sync with what's actually being
          // shown. Without this, `_current` stays `Language.defaultLanguage`
          // (English/LTR) until the `/i18n/languages` fetch below succeeds —
          // if that fetch fails (offline, timeout, etc.), the app would be
          // stuck showing cached non-English strings while `locale`/`isRtl`
          // (which read off `_current`) still report English/LTR, and the
          // language picker would show only English as a choice even though
          // a different language is actually selected and cached.
          if (saved != _current.code) {
            final placeholder = Language(
              code: saved,
              name: saved,
              nativeName: saved,
              flag: '🌐',
              direction: savedIsRtl ? 'rtl' : 'ltr',
              isDefault: false,
            );
            _current = placeholder;
            if (!_languages.any((l) => l.code == saved)) {
              _languages = [..._languages, placeholder];
            }
          }
          _loading = false;
          notifyListeners();
        }
      }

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
      if (_strings.keys.isEmpty) _strings = _build(_current.code, const {}, _current.isRtl);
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

      // Instant swap: apply cache for the new lang first
      final cached = _readCache(code);
      if (cached != null && cached.isNotEmpty) {
        _strings = _build(code, cached, target.isRtl);
        _loading = false;
        notifyListeners();
      } else {
        // Nothing saved for this language yet: show the built-in texts at once.
        _strings = _build(code, const {}, target.isRtl);
        _loading = false;
        notifyListeners();
      }

      await prefs.setString(_prefsKey, code);
      await _loadStrings();
    } catch (e) {
      debugPrint('setLanguage error: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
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
    try {
      final res = await api.get('/i18n/translations/${_current.code}');
      final map = Map<String, String>.from(res.data as Map);
      if (map.isEmpty) {
        debugPrint('loadStrings: empty map for ${_current.code}');
        return;
      }
      _strings = _build(_current.code, map, _current.isRtl);
      await _writeCache(_current.code, map);
      debugPrint('✅ Loaded ${map.length} strings for ${_current.code} (cached)');
    } catch (e) {
      debugPrint('loadStrings error: $e');
      if (_strings.keys.isEmpty) _strings = _build(_current.code, const {}, _current.isRtl);
    }
  }

  Future<void> reload() async {
    await _loadStrings();
    notifyListeners();
  }
}
