import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../models/league.dart';

class LeagueProvider extends ChangeNotifier {
  final ApiClient api;

  LeagueProvider(this.api);

  LeagueData _data = LeagueData.empty;
  List<LeagueHistoryEntry> _history = [];
  bool _loading = false;
  bool _loaded = false;

  LeagueData get data => _data;
  List<LeagueHistoryEntry> get history => _history;
  bool get loading => _loading;

  Future<void> load({bool force = false}) async {
    if (_loaded && !force) return;
    _loading = true;
    notifyListeners();
    try {
      final res = await api.get('/learning/league');
      _data = LeagueData.fromJson(res.data as Map<String, dynamic>);
      _loaded = true;
    } catch (e) {
      debugPrint('load league: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadHistory() async {
    try {
      final res = await api.get('/learning/league/history');
      _history = (res.data as List)
          .map((j) => LeagueHistoryEntry.fromJson(j as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('load history: $e');
    }
  }
}
