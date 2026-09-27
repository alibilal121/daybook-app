import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../models/profile.dart';

class ProfileProvider extends ChangeNotifier {
  final ApiClient api;

  ProfileProvider(this.api);

  ProfileStats _stats = ProfileStats.empty;
  List<StreakDay> _calendar = [];
  List<ActivityItem> _activity = [];
  List<Map<String, dynamic>> _wins = [];
  bool _loading = false;
  bool _loaded = false;
  bool _statsFailed = false;

  // Whether the profile screen's own scroll position has passed its cover
  // photo — read by the shared dashboard AppBar to decide whether it's
  // still floating transparent over the photo or has become solid.
  bool _scrolledPastCover = false;
  bool get scrolledPastCover => _scrolledPastCover;
  void setScrolledPastCover(bool value) {
    if (_scrolledPastCover == value) return;
    _scrolledPastCover = value;
    notifyListeners();
  }

  ProfileStats get stats => _stats;
  List<StreakDay> get calendar => _calendar;
  List<ActivityItem> get activity => _activity;
  List<Map<String, dynamic>> get wins => _wins;
  bool get loading => _loading;
  bool get statsFailed => _statsFailed;

  DateTime? _lastFetched;
  static const _cacheWindow = Duration(seconds: 30);

  Future<void> loadAll({bool force = false}) async {
    if (_loading) return;
    if (_loaded && !force && _lastFetched != null &&
        DateTime.now().difference(_lastFetched!) < _cacheWindow) {
      return;
    }
    _loading = true;
    notifyListeners();
    try {
      await Future.wait([
        _loadStats(),
        _loadCalendar(),
        _loadActivity(),
        _loadWins(),
      ]);
      _loaded = true;
      _lastFetched = DateTime.now();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadStats() async {
    try {
      final res = await api.get('/learning/profile/stats');
      _stats = ProfileStats.fromJson(res.data as Map<String, dynamic>);
      _statsFailed = false;
    } catch (e) {
      debugPrint('loadStats: $e');
      _statsFailed = true;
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

  Future<void> _loadWins() async {
    try {
      final res = await api.get('/wins');
      _wins = (res.data as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      debugPrint('loadWins: $e');
    }
  }
}
