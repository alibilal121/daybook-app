import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds app-level preferences: theme mode, sound, notifications.
/// Persisted to SharedPreferences so choices survive app restarts.
class AppSettingsProvider extends ChangeNotifier {
  static const _kTheme = 'settings_theme_mode';
  static const _kSound = 'settings_sound_enabled';
  static const _kNotif = 'settings_notifications_enabled';
  static const _kGoal = 'settings_daily_goal_minutes';
  static const _kTimeFormat = 'settings_chat_time_format';

  final SharedPreferences _prefs;

  AppSettingsProvider(this._prefs) {
    _themeMode = _readThemeMode();
    if (_prefs.getString(_kTheme) == null) {
      _prefs.setString(_kTheme, 'system');
    }
    _soundEnabled = _prefs.getBool(_kSound) ?? true;
    _notificationsEnabled = _prefs.getBool(_kNotif) ?? true;
    _dailyGoalMinutes = _prefs.getInt(_kGoal) ?? 10;
    // '12h' or '24h'. A per-device display preference (like theme mode),
    // not something that needs to sync across a user's devices.
    _timeFormat = _prefs.getString(_kTimeFormat) ?? '24h';
  }

  late ThemeMode _themeMode;
  late bool _soundEnabled;
  late bool _notificationsEnabled;
  late int _dailyGoalMinutes;
  late String _timeFormat;

  ThemeMode get themeMode => _themeMode;
  bool get soundEnabled => _soundEnabled;
  bool get notificationsEnabled => _notificationsEnabled;
  int get dailyGoalMinutes => _dailyGoalMinutes;
  String get timeFormat => _timeFormat;
  bool get is24HourTime => _timeFormat != '12h';

  ThemeMode _readThemeMode() {
    final raw = _prefs.getString(_kTheme);
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  String get themeModeName {
    switch (_themeMode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    await _prefs.setString(_kTheme, themeModeName);
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool enabled) async {
    if (enabled == _soundEnabled) return;
    _soundEnabled = enabled;
    await _prefs.setBool(_kSound, enabled);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    if (enabled == _notificationsEnabled) return;
    _notificationsEnabled = enabled;
    await _prefs.setBool(_kNotif, enabled);
    notifyListeners();
  }

  Future<void> setDailyGoalMinutes(int minutes) async {
    if (minutes == _dailyGoalMinutes) return;
    _dailyGoalMinutes = minutes;
    await _prefs.setInt(_kGoal, minutes);
    notifyListeners();
  }

  /// [format] is '12h' or '24h'.
  Future<void> setTimeFormat(String format) async {
    if (format == _timeFormat) return;
    _timeFormat = format;
    await _prefs.setString(_kTimeFormat, format);
    notifyListeners();
  }
}
