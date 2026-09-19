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

  int get todayPoints => _todayPoints;
  int get weekPoints => _weekPoints;
  int get totalPoints => _totalPoints;
  List<PointEntry> get breakdown => _breakdown;

  Future<void> loadPoints() async {
    try {
      final response = await _api.get('/points/total');
      _totalPoints = response.data['total'] ?? 0;
      _breakdown = [
        PointEntry(label: 'Tasks completed', points: 15),
        PointEntry(label: 'Health full', points: 15),
        PointEntry(label: 'Movement hit', points: 10),
        PointEntry(label: 'Small wins', points: 10),
      ];
      _todayPoints = 40;
      _weekPoints = 120;
      notifyListeners();
    } catch (e) {
      print('Error loading points: $e');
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
      print('Error syncing points: $e');
    }
  }
}
