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
  bool _mistakesError = false;
  bool _summaryFailed = false;
  final Set<String> _guidebookError = {};
  final Set<String> _guidebookLoading = {};

  PracticeSummary get summary => _summary;
  List<MistakeItem> get mistakes => _mistakes;
  bool get loadingMistakes => _loadingMistakes;
  bool get mistakesFailed => _mistakesError;
  bool get summaryFailed => _summaryFailed;

  Guidebook? guidebookFor(String unitId) => _guidebooks[unitId];
  LegendaryStatus? legendaryFor(String lessonId) => _legendary[lessonId];
  bool guidebookFailed(String unitId) => _guidebookError.contains(unitId);
  bool isLoadingGuidebook(String unitId) => _guidebookLoading.contains(unitId);

  Future<void> loadSummary() async {
    try {
      final res = await api.get('/learning/practice/summary');
      _summary = PracticeSummary.fromJson(res.data as Map<String, dynamic>);
      _summaryFailed = false;
      notifyListeners();
    } catch (e) {
      debugPrint('loadSummary: $e');
      _summaryFailed = true;
      notifyListeners();
    }
  }

  Future<void> loadMistakes({bool force = false}) async {
    if (!force && _mistakes.isNotEmpty) return;
    _loadingMistakes = true;
    _mistakesError = false;
    notifyListeners();
    try {
      final res = await api.get('/learning/practice/mistakes');
      _mistakes = (res.data as List)
          .map((j) => MistakeItem.fromJson(j as Map<String, dynamic>))
          .toList();
      _mistakesError = false;
    } catch (e) {
      debugPrint('loadMistakes: $e');
      _mistakes = [];
      _mistakesError = true;
    } finally {
      _loadingMistakes = false;
      notifyListeners();
    }
  }

  Future<void> markMistakeCorrect(int id) async {
    try {
      await api.post('/learning/practice/mistakes/$id/correct', data: {});
    } catch (e) {
      debugPrint('markMistakeCorrect: $e');
    }
  }

  /// Records a wrong answer against `POST /practice/mistakes` so it shows up
  /// in the practice hub's mistake-review list. Mounted at the router root
  /// in erydu-api (routes/practiceRoutes.js), not under `/learning` like the
  /// list/summary endpoints — verified against the actual route handler.
  Future<void> recordMistake({
    required String exerciseId,
    required String lessonId,
    String? courseId,
    String? userAnswer,
    String? correctAnswer,
  }) async {
    try {
      await api.post('/practice/mistakes', data: {
        'exerciseId': exerciseId,
        'lessonId': lessonId,
        if (courseId != null && courseId.isNotEmpty) 'courseId': courseId,
        if (userAnswer != null) 'userAnswer': userAnswer,
        if (correctAnswer != null) 'correctAnswer': correctAnswer,
      });
    } catch (e) {
      debugPrint('recordMistake: $e');
    }
  }

  Future<Guidebook?> loadGuidebook(String unitId) async {
    if (_guidebooks.containsKey(unitId)) return _guidebooks[unitId];
    _guidebookLoading.add(unitId);
    _guidebookError.remove(unitId);
    notifyListeners();
    try {
      final res = await api.get('/learning/guidebook/$unitId');
      final g = Guidebook.fromJson(res.data as Map<String, dynamic>);
      _guidebooks[unitId] = g;
      return g;
    } catch (e) {
      debugPrint('loadGuidebook: $e');
      _guidebookError.add(unitId);
      return null;
    } finally {
      _guidebookLoading.remove(unitId);
      notifyListeners();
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
    _mistakesError = false;
    _summaryFailed = false;
    _guidebooks.clear();
    _guidebookError.clear();
    _guidebookLoading.clear();
    _legendary.clear();
    notifyListeners();
  }
}
