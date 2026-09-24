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

  UserPrefs get prefs => _prefs;
  bool get loading => _loading;
  bool get loaded => _loaded;
  bool get loadFailed => _loadFailed;
  bool get needsOnboarding => _loaded && !_prefs.onboardingComplete;

  Future<void> load({bool force = false}) async {
    if (_loaded && !force) return;
    _loading = true;
    notifyListeners();
    try {
      final res = await api.get('/user/prefs');
      _prefs = UserPrefs.fromJson(res.data as Map<String, dynamic>);
      _loadFailed = false;
    } catch (e) {
      debugPrint('load prefs: $e');
      _loadFailed = true;
    } finally {
      _loading = false;
      _loaded = true;
      notifyListeners();
    }
  }

  Future<bool> setDailyGoal(int minutes) async {
    try {
      await api.post('/user/prefs/daily-goal', data: {'minutes': minutes});
      _prefs = UserPrefs(
        dailyGoalMinutes: minutes,
        onboardingComplete: true,
        gems: _prefs.gems,
        streakFreezes: _prefs.streakFreezes,
      );
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('setDailyGoal: $e');
      return false;
    }
  }
}
