import 'package:flutter/material.dart';
import '../core/api/api_client.dart';
import '../models/gamification.dart';

class GamificationProvider extends ChangeNotifier {
  GamificationProvider(this.api);
  final ApiClient api;

  GamificationSummary? _summary;
  List<Quest> _quests = [];
  bool _loadingSummary = false;
  bool _loadingQuests = false;
  String? _error;

  GamificationSummary? get summary => _summary;
  List<Quest> get quests => _quests;
  bool get loadingSummary => _loadingSummary;
  bool get loadingQuests => _loadingQuests;
  String? get error => _error;

  // ── Load summary ───────────────────────────
  Future<void> loadSummary({bool force = false}) async {
    if (_summary != null && !force) return;
    _loadingSummary = true;
    _error = null;
    notifyListeners();

    try {
      final res = await api.get('/learning/gamification/summary');
      // ignore: avoid_print
      print('>>> [hearts] RAW: ${res.data}');
      _summary = GamificationSummary.fromJson(
        res.data as Map<String, dynamic>,
      );
      // ignore: avoid_print
      print(
          '>>> [hearts] PARSED: hearts=${_summary!.hearts} maxHearts=${_summary!.maxHearts}');
    } catch (e) {
      debugPrint('loadSummary error: $e');
      _error = 'Could not load gamification stats';
    } finally {
      _loadingSummary = false;
      notifyListeners();
    }
  }

  // ── Load quests ────────────────────────────
  Future<void> loadQuests({bool force = false}) async {
    if (_quests.isNotEmpty && !force) return;
    _loadingQuests = true;
    notifyListeners();

    try {
      final res = await api.get('/learning/gamification/quests');
      _quests = (res.data as List)
          .map((j) => Quest.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('loadQuests error: $e');
    } finally {
      _loadingQuests = false;
      notifyListeners();
    }
  }

  // ── Spend gems ─────────────────────────────
  Future<Map<String, dynamic>> spendGems(String item) async {
    try {
      final res = await api.post('/learning/gem-store/purchase', data: {
        'item': item,
      });
      await loadSummary(force: true);
      return {'success': true, ...(res.data as Map<String, dynamic>)};
    } catch (e) {
      final msg =
          (e as dynamic).response?.data?['error'] ?? 'Failed to spend gems';
      return {'success': false, 'error': msg};
    }
  }

  // ── Use streak freeze ──────────────────────
  Future<bool> useStreakFreeze() async {
    try {
      await api.post('/gamification/streak/repair');
      await loadSummary(force: true);
      return true;
    } catch (e) {
      debugPrint('useStreakFreeze error: $e');
      return false;
    }
  }

  // ── Convenience ────────────────────────────
  int get hearts => _summary?.hearts ?? 5;
  int get maxHearts => _summary?.maxHearts ?? 5;
  int get gems => _summary?.gems ?? 0;
  int get streak => _summary?.streak ?? 0;
  int get level => _summary?.level ?? 1;

  void clear() {
    _summary = null;
    _quests = [];
    notifyListeners();
  }
}
