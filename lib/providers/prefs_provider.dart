import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../models/user_prefs.dart';

class PrefsProvider extends ChangeNotifier {
  final ApiClient api;

  PrefsProvider(this.api);

  UserPrefs _prefs = UserPrefs.empty;
  bool _loading = false;
  bool _loaded = false;
  bool _loadFailed = false;
  int? _accountId;
  int _generation = 0;

  bool loadedForAccount(int? userId) =>
      userId != null && _accountId == userId && _loaded;

  /// Account changes must never reuse the previous user's first-run flag.
  void resetForAccount(int? userId) {
    if (_accountId == userId) return;
    _generation++;
    _accountId = userId;
    _prefs = UserPrefs.empty;
    _loading = false;
    _loaded = false;
    _loadFailed = false;
    notifyListeners();
  }

  UserPrefs get prefs => _prefs;
  bool get loading => _loading;
  bool get loaded => _loaded;
  bool get loadFailed => _loadFailed;

  /// A fetch failure (offline, timeout) still flips [loaded] to `true` in
  /// `load()`'s `finally` — otherwise the app would hang forever waiting
  /// on a network call that's never coming. But that means `_prefs` is
  /// just `UserPrefs.empty` (`onboardingComplete: false`) at that point,
  /// not real data — so a failed load must NOT be read as "onboarding
  /// needed". A returning user only reaches this authenticated branch at
  /// all because they have a cached token, i.e. they've very likely
  /// onboarded before; assuming so (skip onboarding) when we genuinely
  /// don't know is the safe default, not re-running first-run onboarding
  /// on someone mid-lesson just because they're offline at launch.
  bool get needsOnboarding =>
      _loaded && !_loadFailed && !_prefs.onboardingComplete;

  Future<void> load({bool force = false, int? userId}) async {
    if (userId != null && _accountId != userId) resetForAccount(userId);
    final generation = _generation;
    if (_loading || (_loaded && !force)) return;
    _loading = true;
    notifyListeners();
    try {
      final res = await api.get('/user/prefs');
      if (generation != _generation) return;
      _prefs = UserPrefs.fromJson(res.data as Map<String, dynamic>);
      _loadFailed = false;
    } catch (e) {
      debugPrint('load prefs: $e');
      if (generation != _generation) return;
      _loadFailed = true;
    } finally {
      if (generation == _generation) {
        _loading = false;
        _loaded = true;
        notifyListeners();
      }
    }
  }

  Future<bool> setDailyGoal(int minutes) async {
    try {
      await api.post('/user/prefs/daily-goal', data: {'minutes': minutes});
      _prefs =
          _prefs.copyWith(dailyGoalMinutes: minutes, onboardingComplete: true);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('setDailyGoal: $e');
      return false;
    }
  }

  /// Weekly new-word goal (25, 50, 100, 200 or 300).
  Future<bool> setWeeklyGoal(int words) async {
    try {
      await api.post('/onboarding/weekly-goal', data: {'words': words});
      _prefs = _prefs.copyWith(weeklyWordGoal: words);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('setWeeklyGoal: $e');
      return false;
    }
  }

  /// Local mirror after the setup flow saved school status on the server.
  void markSchoolMode(String mode) {
    _prefs = _prefs.copyWith(schoolMode: mode);
    notifyListeners();
  }
}
