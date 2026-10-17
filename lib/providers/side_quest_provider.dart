import 'package:flutter/foundation.dart';
import '../core/api/api_client.dart';
import '../models/side_quest.dart';

class SideQuestProvider extends ChangeNotifier {
  final ApiClient api;

  SideQuestProvider(this.api);

  List<SideQuest> _quests = [];
  bool _loading = false;
  bool _questsError = false;
  String? startError;
  String? submitError;

  List<SideQuest> get quests => _quests;
  bool get loading => _loading;
  bool get questsFailed => _questsError;

  Future<void> loadQuests({bool force = false}) async {
    if (_quests.isNotEmpty && !force) return;
    _loading = true;
    _questsError = false;
    notifyListeners();
    try {
      final res = await api.get('/side-quests');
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
    startError = null;
    try {
      final res = await api.post(
        '/side-quests/${Uri.encodeComponent(questId)}/start',
        data: {},
      );
      // The list endpoint includes localized titles, while the start payload
      // currently only includes English. Carry its translations into play.
      final raw = Map<String, dynamic>.from(res.data as Map);
      final quest = raw['quest'];
      if (quest is Map) {
        final details = Map<String, dynamic>.from(quest);
        for (final item in _quests) {
          if (item.id == questId) {
            details['title_ar'] ??= item.titleAr;
            details['description_ar'] ??= item.descriptionAr;
            break;
          }
        }
        raw['quest'] = details;
      }
      return SideQuestSession.fromJson(raw);
    } catch (e) {
      debugPrint('startQuest: $e');
      startError = e.toString();
      return null;
    }
  }

  Future<SideQuestResult?> submitQuest({
    required String questId,
    required int correctCount,
    required int totalCount,
    required int timeLeftMs,
  }) async {
    submitError = null;
    try {
      final res = await api.post(
        '/side-quests/${Uri.encodeComponent(questId)}/submit',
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
      submitError = e.toString();
      return null;
    }
  }
}
