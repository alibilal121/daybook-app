import 'package:flutter/material.dart';

import '../core/api/api_client.dart';
import '../models/point_entry.dart';

class PointProvider extends ChangeNotifier {
  PointProvider(this._api) {
    loadPoints();
  }
  final ApiClient _api;
  int _todayPoints = 0;
  int _weekPoints = 0;
  int _totalPoints = 0;
  List<PointEntry> _breakdown = [];
  bool _loading = false;
  bool _loadFailed = false;

  int get todayPoints => _todayPoints;
  int get weekPoints => _weekPoints;
  int get totalPoints => _totalPoints;
  List<PointEntry> get breakdown => _breakdown;
  bool get loading => _loading;
  bool get loadFailed => _loadFailed;

  Future<void> loadPoints() async {
    _loading = true;
    notifyListeners();
    try {
      final response = await _api.get('/points/total');
      final data = response.data;
      _totalPoints =
          (data is Map ? (data['total'] as num?) : null)?.toInt() ?? 0;
      // TODO: today/week/breakdown are placeholder values until the
      // backend exposes a real points-breakdown endpoint.
      _breakdown = [
        PointEntry(label: 'Tasks completed', points: 15),
        PointEntry(label: 'Health full', points: 15),
        PointEntry(label: 'Movement hit', points: 10),
        PointEntry(label: 'Small wins', points: 10),
      ];
      _todayPoints = 40;
      _weekPoints = 120;
      _loadFailed = false;
    } catch (e) {
      debugPrint('Error loading points: $e');
      _loadFailed = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> syncPoints(int points, {Map<String, dynamic>? details}) async {
    try {
      await _api.post('/points/sync', data: {
        'date': DateTime.now().toIso8601String().split('T')[0],
        'points': points,
        'details': details ?? {},
      });
      await loadPoints();
    } catch (e) {
      debugPrint('Error syncing points: $e');
    }
  }
}
