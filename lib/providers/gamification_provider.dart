import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/api/api_exception.dart';
import '../core/api/api_client.dart';
import '../models/gamification.dart';

class GamificationProvider extends ChangeNotifier {
  GamificationProvider(this.api);
  final ApiClient api;

  GamificationSummary? _summary;
  List<Quest> _quests = [];
  bool _loadingSummary = false;
  bool _loadingQuests = false;
  bool _questsLoaded = false;
  bool _questsFailed = false;
  DateTime? _questRetryAfter;
  int _questGeneration = 0;
  String? _error;

  GamificationSummary? get summary => _summary;
  List<Quest> get quests => _quests;
  bool get loadingSummary => _loadingSummary;
  bool get loadingQuests => _loadingQuests;
  bool get questsFailed => _questsFailed;
  String? get error => _error;

  bool _disposed = false;
  bool _postFrameNotificationPending = false;

  // loadSummary/loadQuests are also called by widgets during navigation,
  // refresh and animation lifecycle. They set loading flags synchronously.
  // Never notify Provider's inherited widget while Flutter is building.
  @override
  void notifyListeners() {
    if (_disposed) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      if (_postFrameNotificationPending) return;
      _postFrameNotificationPending = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _postFrameNotificationPending = false;
        if (!_disposed) super.notifyListeners();
      });
      return;
    }
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // ── Load summary ───────────────────────────
  Future<void> loadSummary({bool force = false}) async {
    if (_summary != null && !force) return;
    _loadingSummary = true;
    _error = null;
    notifyListeners();

    try {
      final res = await api.get('/learning/gamification/summary');
      _summary = GamificationSummary.fromJson(res.data as Map<String, dynamic>);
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
    // Concurrent requests used to race on Home refresh and repeatedly hammer
    // the same endpoint after a connection failure. Explicit refresh still
    // bypasses the cooldown, but never starts a second in-flight request.
    if (_loadingQuests) return;
    if (_questsLoaded && !force) return;
    if (!force &&
        _questRetryAfter != null &&
        DateTime.now().isBefore(_questRetryAfter!)) {
      return;
    }
    final generation = _questGeneration;
    _loadingQuests = true;
    _questsFailed = false;
    notifyListeners();

    try {
      List<Quest>? loaded;
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          final res = await api.get('/learning/gamification/quests');
          loaded = (res.data as List)
              .map((j) => Quest.fromJson(j as Map<String, dynamic>))
              .toList();
          break;
        } on ApiException catch (e) {
          // Only transient transport/timeouts get one bounded retry.
          // Auth errors and invalid responses must not loop.
          final transient =
              e.statusCode == null &&
              (e.isNetwork ||
                  e.message.contains('timed out') ||
                  e.message.contains('connection'));
          if (!transient || attempt == 1) rethrow;
          await Future<void>.delayed(const Duration(milliseconds: 750));
        }
      }
      if (generation != _questGeneration) return;
      _quests = loaded ?? [];
      _questsLoaded = true; // Empty is valid; don't refetch on every rebuild.
      _questsFailed = false;
      _questRetryAfter = null;
    } catch (e) {
      if (generation != _questGeneration) return;
      _questsFailed = true;
      _questRetryAfter = DateTime.now().add(const Duration(seconds: 20));
      // Keep last successful quests visible during a temporary outage.
      debugPrint('loadQuests: request failed; cached quests retained ($e)');
    } finally {
      if (generation == _questGeneration) {
        _loadingQuests = false;
        notifyListeners();
      }
    }
  }

  // ── Spend gems ─────────────────────────────
  Future<Map<String, dynamic>> spendGems(String item) async {
    try {
      final res = await api.post(
        '/learning/gem-store/purchase',
        data: {'item': item},
      );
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
    _questGeneration++;
    _summary = null;
    _quests = [];
    _questsLoaded = false;
    _questsFailed = false;
    _loadingQuests = false;
    _questRetryAfter = null;
    notifyListeners();
  }
}
