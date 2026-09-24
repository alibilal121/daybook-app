import 'api_client.dart';
import 'api_exception.dart';

class ExtraApi {
  ExtraApi(this._api);
  final ApiClient _api;

  Future<String?> recaptchaSiteKey() async {
    try {
      final r = await _api.get('/auth/providers');
      final data = r.data;
      if (data is Map && data['recaptcha'] is Map) {
        final r2 = data['recaptcha'] as Map;
        if (r2['enabled'] == true) return r2['siteKey']?.toString();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> radioProgress(String episodeId, int positionSeconds) async {
    try {
      await _api.post('/learning/radio/episodes/$episodeId/progress',
          data: {'position_seconds': positionSeconds});
    } catch (_) {}
  }

  Future<void> radioComplete(String episodeId) async {
    try {
      await _api.post('/learning/radio/episodes/$episodeId/complete');
    } catch (_) {}
  }

  Future<void> storyComplete(String storyId) async {
    try {
      await _api.post('/learning/stories/$storyId/complete');
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> speakingSubmit({
    required String promptId,
    required String audioUrl,
    int? durationSeconds,
    String? transcript,
  }) async {
    try {
      final r = await _api.post(
        '/learning/speaking/prompts/$promptId/submit',
        data: {
          'audio_url': audioUrl,
          if (durationSeconds != null) 'duration_seconds': durationSeconds,
          if (transcript != null) 'transcript': transcript,
        },
      );
      return r.data is Map ? Map<String, dynamic>.from(r.data) : null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> sideQuestStart(String questId) async {
    try {
      final r = await _api.post('/side-quests/$questId/start');
      return r.data is Map ? Map<String, dynamic>.from(r.data) : null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> sideQuestSubmit({
    required String questId,
    required Map<String, dynamic> answers,
  }) async {
    try {
      final r = await _api.post('/side-quests/$questId/submit',
          data: {'answers': answers});
      return r.data is Map ? Map<String, dynamic>.from(r.data) : null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> repairStreak({int? costXp}) async {
    try {
      await _api.post('/gamification/streak/repair',
          data: {if (costXp != null) 'cost_xp': costXp});
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> freezeStreak() async {
    try {
      await _api.post('/gamification/streak/freeze');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> wagerToday() async {
    try {
      final r = await _api.get('/gamification/wager/today');
      return r.data is Map ? Map<String, dynamic>.from(r.data) : null;
    } catch (_) {
      return null;
    }
  }

  /// Returns `{'success': bool, 'error': String?}` so callers can surface
  /// the server-side rejection reason (e.g. insufficient XP balance).
  Future<Map<String, dynamic>> placeWager(
      {required int xp, required int lessonsTarget}) async {
    try {
      await _api.post('/gamification/wager/place',
          data: {'xp': xp, 'lessons_target': lessonsTarget});
      return {'success': true};
    } on ApiException catch (e) {
      return {'success': false, 'error': e.message};
    } catch (_) {
      return {'success': false, 'error': null};
    }
  }

  Future<List<Map<String, dynamic>>> matchMadnessLeaderboard(
      {int limit = 20}) async {
    try {
      final r = await _api.get('/learning/match-madness/leaderboard',
          queryParams: {'limit': limit});
      final raw = r.data;
      final list = raw is List ? raw : (raw?['entries'] ?? []);
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>?> legendaryStart(String lessonId) async {
    try {
      final r = await _api.get('/learning/legendary/$lessonId');
      return r.data is Map ? Map<String, dynamic>.from(r.data) : null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> legendaryComplete(String lessonId, {int? xpEarned}) async {
    try {
      await _api.post('/learning/legendary/$lessonId/complete',
          data: {if (xpEarned != null) 'xp_earned': xpEarned});
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> loseHeart() async {
    try {
      await _api.post('/learning/progress/hearts/lose');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> refillHearts() async {
    try {
      final r = await _api.post('/learning/progress/hearts/refill');
      return r.data is Map ? Map<String, dynamic>.from(r.data) : null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveAttempt({
    required String lessonId,
    required int currentExercise,
    int? correctCount,
    int? xpEarned,
    bool? completed,
  }) async {
    try {
      await _api.post('/learning/progress/attempt/$lessonId', data: {
        'current_exercise': currentExercise,
        if (correctCount != null) 'correct_count': correctCount,
        if (xpEarned != null) 'xp_earned': xpEarned,
        if (completed != null) 'completed': completed,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> trackInstall(
      {required String platform, String? appVersion}) async {
    try {
      await _api.post('/installs', data: {
        'platform': platform,
        if (appVersion != null) 'app_version': appVersion,
      });
    } catch (_) {}
  }

  Future<int> pointsTotal() async {
    try {
      final r = await _api.get('/points/total');
      return (r.data?['total'] as int?) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> pointsSync({int? localPoints}) async {
    try {
      await _api.post('/points/sync',
          data: {if (localPoints != null) 'points': localPoints});
    } catch (_) {}
  }
}
