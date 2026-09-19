import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../models/practice.dart';

class PracticeProvider extends ChangeNotifier {
  final ApiClient api;

  PracticeProvider(this.api);

  PracticeSummary _summary = PracticeSummary.empty;
  List<MistakeItem> _mistakes = [];
  final Map<String, Guidebook> _guidebooks = {};
  final Map<String, LegendaryStatus> _legendary = {};

  bool _loadingMistakes = false;

  PracticeSummary get summary => _summary;
  List<MistakeItem> get mistakes => _mistakes;
  bool get loadingMistakes => _loadingMistakes;

  Guidebook? guidebookFor(String unitId) => _guidebooks[unitId];
  LegendaryStatus? legendaryFor(String lessonId) => _legendary[lessonId];

  Future<void> loadSummary() async {
    try {
      final res = await api.get('/learning/practice/summary');
      _summary = PracticeSummary.fromJson(res.data as Map<String, dynamic>);
      notifyListeners();
    } catch (e) {
      debugPrint('loadSummary: $e');
    }
  }

  Future<void> loadMistakes({bool force = false}) async {
    if (!force && _mistakes.isNotEmpty) return;
    _loadingMistakes = true;
    notifyListeners();
    try {
      final res = await api.get('/learning/practice/mistakes');
      _mistakes = (res.data as List)
          .map((j) => MistakeItem.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('loadMistakes: $e');
      _mistakes = [];
    } finally {
      _loadingMistakes = false;
      notifyListeners();
    }
  }

  Future<void> recordMistake({
    required String exerciseId,
    required String lessonId,
    required String courseId,
    required String userAnswer,
    required String correctAnswer,
  }) async {
    try {
      await api.post('/learning/practice/mistakes', data: {
        'exerciseId': exerciseId,
        'lessonId': lessonId,
        'courseId': courseId,
        'userAnswer': userAnswer,
        'correctAnswer': correctAnswer,
      });
    } catch (e) {
      debugPrint('recordMistake: $e');
    }
  }

  Future<void> markMistakeCorrect(int id) async {
    try {
      await api.post('/learning/practice/mistakes/$id/correct', data: {});
    } catch (e) {
      debugPrint('markMistakeCorrect: $e');
    }
  }

  Future<Guidebook?> loadGuidebook(String unitId) async {
    if (_guidebooks.containsKey(unitId)) return _guidebooks[unitId];
    try {
      final res = await api.get('/learning/guidebook/$unitId');
      final g = Guidebook.fromJson(res.data as Map<String, dynamic>);
      _guidebooks[unitId] = g;
      notifyListeners();
      return g;
    } catch (e) {
      debugPrint('loadGuidebook: $e');
      return null;
    }
  }

  Future<LegendaryStatus?> loadLegendary(String lessonId) async {
    try {
      final res = await api.get('/learning/legendary/$lessonId');
      final s = LegendaryStatus.fromJson(res.data as Map<String, dynamic>);
      _legendary[lessonId] = s;
      notifyListeners();
      return s;
    } catch (e) {
      debugPrint('loadLegendary: $e');
      return null;
    }
  }

  Future<bool> completeLegendary(String lessonId, int score) async {
    try {
      await api.post('/learning/legendary/$lessonId/complete', data: {
        'score': score,
      });
      await loadLegendary(lessonId);
      await loadSummary();
      return true;
    } catch (e) {
      debugPrint('completeLegendary: $e');
      return false;
    }
  }

  void clear() {
    _summary = PracticeSummary.empty;
    _mistakes = [];
    _guidebooks.clear();
    _legendary.clear();
    notifyListeners();
  }
}
