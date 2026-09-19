import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds app-level preferences: theme mode, sound, notifications.
/// Persisted to SharedPreferences so choices survive app restarts.
class AppSettingsProvider extends ChangeNotifier {
  static const _kTheme = 'settings_theme_mode';
  static const _kSound = 'settings_sound_enabled';
  static const _kNotif = 'settings_notifications_enabled';
  static const _kGoal = 'settings_daily_goal_minutes';

  final SharedPreferences _prefs;

  AppSettingsProvider(this._prefs) {
    _themeMode = _readThemeMode();
    _soundEnabled = _prefs.getBool(_kSound) ?? true;
    _notificationsEnabled = _prefs.getBool(_kNotif) ?? true;
    _dailyGoalMinutes = _prefs.getInt(_kGoal) ?? 10;
  }

  late ThemeMode _themeMode;
  late bool _soundEnabled;
  late bool _notificationsEnabled;
  late int _dailyGoalMinutes;

  ThemeMode get themeMode => _themeMode;
  bool get soundEnabled => _soundEnabled;
  bool get notificationsEnabled => _notificationsEnabled;
  int get dailyGoalMinutes => _dailyGoalMinutes;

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
}
