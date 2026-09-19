import 'package:flutter/material.dart';
import '../models/win.dart';

class WinProvider extends ChangeNotifier {
  WinProvider() {
    _loadWins();
  }
  List<Win> _wins = [];
  String _tomorrowPriority = '';
  String _whyText = '';

  List<Win> get wins => _wins;
  String get tomorrowPriority => _tomorrowPriority;
  String get whyText => _whyText;

  void _loadWins() {
    _wins = [
      Win(
          id: '1',
          text: 'Finished the project proposal',
          date: DateTime.now().toIso8601String()),
    ];
  }

  void addWin(String text) {
    final win = Win(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      date: DateTime.now().toIso8601String(),
    );
    _wins.insert(0, win);
    notifyListeners();
  }

  void toggleWin(String id) {
    final index = _wins.indexWhere((w) => w.id == id);
    if (index != -1) {
      _wins[index].done = !_wins[index].done;
      notifyListeners();
    }
  }

  void setTomorrowPriority(String text) {
    _tomorrowPriority = text;
    notifyListeners();
  }

  void setWhyText(String text) {
    _whyText = text;
    notifyListeners();
  }
}
