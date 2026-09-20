import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../models/profile.dart';

class ProfileProvider extends ChangeNotifier {
  final ApiClient api;

  ProfileProvider(this.api);

  ProfileStats _stats = ProfileStats.empty;
  List<StreakDay> _calendar = [];
  List<ActivityItem> _activity = [];
  bool _loading = false;
  bool _loaded = false;

  ProfileStats get stats => _stats;
  List<StreakDay> get calendar => _calendar;
  List<ActivityItem> get activity => _activity;
  bool get loading => _loading;

  Future<void> loadAll({bool force = false}) async {
    if (_loaded && !force) return;
    _loading = true;
    notifyListeners();
    try {
      await Future.wait([
        _loadStats(),
        _loadCalendar(),
        _loadActivity(),
      ]);
      _loaded = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadStats() async {
    try {
      final res = await api.get('/learning/profile/stats');
      _stats = ProfileStats.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      debugPrint('loadStats: $e');
    }
  }

  Future<void> _loadCalendar() async {
    try {
      final res = await api.get('/learning/profile/streak-calendar?days=30');
      _calendar = (res.data as List)
          .map((j) => StreakDay.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      // Endpoint not yet deployed — silent 404. When it lands on the
      // backend this will start populating automatically.
      if (!e.toString().contains('404')) {
        debugPrint('loadCalendar: $e');
      }
    }
  }

  Future<void> _loadActivity() async {
    try {
      final res = await api.get('/learning/profile/activity?limit=20');
      _activity = (res.data as List)
          .map((j) => ActivityItem.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('loadActivity: $e');
    }
  }
}
