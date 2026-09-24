import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../models/side_quest.dart';

class SideQuestProvider extends ChangeNotifier {
  final ApiClient api;

  SideQuestProvider(this.api);

  List<SideQuest> _quests = [];
  bool _loading = false;
  bool _questsError = false;

  List<SideQuest> get quests => _quests;
  bool get loading => _loading;
  bool get questsFailed => _questsError;

  Future<void> loadQuests({bool force = false}) async {
    if (_quests.isNotEmpty && !force) return;
    _loading = true;
    _questsError = false;
    notifyListeners();
    try {
      final res = await api.get('/learning/side-quests');
      _quests = (res.data as List)
          .map((j) => SideQuest.fromJson(j as Map<String, dynamic>))
          .toList();
      _questsError = false;
    } catch (e) {
      debugPrint('loadQuests: $e');
      _questsError = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<SideQuestSession?> startQuest(String questId) async {
    try {
      final res = await api.post(
        '/learning/side-quests/$questId/start',
        data: {},
      );
      return SideQuestSession.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      debugPrint('startQuest: $e');
      return null;
    }
  }

  Future<SideQuestResult?> submitQuest({
    required String questId,
    required int correctCount,
    required int totalCount,
    required int timeLeftMs,
  }) async {
    try {
      final res = await api.post(
        '/learning/side-quests/$questId/submit',
        data: {
          'correctCount': correctCount,
          'totalCount': totalCount,
          'timeLeftMs': timeLeftMs,
        },
      );
      await loadQuests(force: true);
      return SideQuestResult.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      debugPrint('submitQuest: $e');
      return null;
    }
  }
}
