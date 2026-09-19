import 'package:flutter/material.dart';
import '../models/health_item.dart';

class HealthProvider extends ChangeNotifier {
  HealthProvider() {
    _initDefaultItems();
  }
  List<HealthItem> _items = [];
  int _waterCount = 0;
  int _steps = 0;
  int _sleepHours = 0;
  int _sleepRating = 0;

  List<HealthItem> get items => _items;
  int get waterCount => _waterCount;
  int get steps => _steps;
  int get sleepHours => _sleepHours;
  int get sleepRating => _sleepRating;
  bool get allMedsChecked => _items.every((i) => i.checked);
  bool get waterFull => _waterCount >= 5;
  bool get movementMet => _steps >= 8000;

  void _initDefaultItems() {
    _items = [
      HealthItem(
          id: 'h1', label: 'Magnesium (AM)', time: '08:00', isExample: true),
      HealthItem(
          id: 'h2', label: 'Vitamin D (AM)', time: '08:00', isExample: true),
      HealthItem(
          id: 'h3',
          label: 'Multivitamin (lunch)',
          time: '12:00',
          isExample: true),
      HealthItem(
          id: 'h4', label: 'Melatonin (night)', time: '22:00', isExample: true),
    ];
  }

  void toggleItem(String id) {
    final index = _items.indexWhere((i) => i.id == id);
    if (index != -1) {
      _items[index].checked = !_items[index].checked;
      notifyListeners();
    }
  }

  void setWaterCount(int count) {
    _waterCount = count.clamp(0, 5);
    notifyListeners();
  }

  void setSteps(int steps) {
    _steps = steps;
    notifyListeners();
  }

  void setSleep(int hours, int rating) {
    _sleepHours = hours;
    _sleepRating = rating;
    notifyListeners();
  }
}
