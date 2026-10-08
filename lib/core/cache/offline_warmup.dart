import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';

/// Saves the answers the main tabs need (Home, Languages, School, You) while the
/// phone is online, so they open offline even if the learner never visited them
/// before going offline. Every request goes through [ApiClient.get], which keeps
/// the saved copy. Runs in the background; failures are ignored.
class OfflineWarmup {
  static const _stampKey = 'offline_warmup_at';
  static const _every = Duration(hours: 3);
  static bool _running = false;

  static Future<void> run(ApiClient api, SharedPreferences prefs,
      {required bool online, bool force = false}) async {
    if (_running || !online) return;
    final last = prefs.getInt(_stampKey) ?? 0;
    if (!force && DateTime.now().millisecondsSinceEpoch - last < _every.inMilliseconds) return;
    _running = true;
    try {
      final lang = api.currentLang;

      Future<dynamic> get(String path, {Map<String, dynamic>? q}) async {
        try {
          return (await api.get(path, queryParams: q)).data;
        } catch (e) {
          debugPrint('warmup $path: $e');
          return null;
        }
      }

      Future<void> batch(List<Future<dynamic> Function()> jobs) async {
        for (var i = 0; i < jobs.length; i += 4) {
          await Future.wait(jobs.skip(i).take(4).map((j) => j()));
        }
      }

      // Home + You
      await batch([
        () => get('/learning/progress'),
        () => get('/learning/gamification/summary'),
        () => get('/learning/profile/stats'),
        () => get('/learning/profile/streak-calendar?days=30'),
        () => get('/learning/profile/activity?limit=20'),
        () => get('/settings'),
        () => get('/user/prefs'),
        () => get('/tasks'),
        () => get('/widgets'),
        () => get('/widgets/user/installed'),
        () => get('/wins'),
        () => get('/points/total'),
        () => get('/notifications/unread-count'),
        () => get('/notifications?limit=30'),
        () => get('/social/stats'),
        () => get('/social/friends'),
        () => get('/social/requests'),
        () => get('/social/feed?limit=30'),
        () => get('/library/mine'),
        () => get('/marketplace/in-progress'),
        () => get('/payments/my-orders'),
        () => get('/subscriptions/me'),
        () => get('/subscriptions/plans'),
        () => get('/legal/pages'),
      ]);

      // Languages: courses, the active course's units and every unit's lessons.
      final courses = await get('/learning/courses');
      await get('/learning/courses', q: {'lang': 'en'});
      final ids = <String>{
        if ((prefs.getString('active_course_id') ?? '').isNotEmpty) prefs.getString('active_course_id')!,
        if ((prefs.getString('learning_course_id') ?? '').isNotEmpty) prefs.getString('learning_course_id')!,
      };
      if (ids.isEmpty && courses is List && courses.isNotEmpty && courses.first is Map) {
        ids.add('${(courses.first as Map)['id']}');
      }
      for (final id in ids) {
        final units = await get('/learning/courses/$id/units');
        final list = units is Map ? (units['units'] ?? units['data']) : units;
        if (list is List) {
          await batch([
            for (final u in list)
              if (u is Map && u['id'] != null) () => get('/learning/units/${u['id']}/lessons'),
          ]);
        }
      }
      await batch([
        () => get('/learning/stories'),
        () => get('/learning/review/due'),
        () => get('/learning/side-quests'),
        () => get('/learning/speaking/prompts'),
        () => get('/learning/radio/episodes'),
      ]);

      // School: curriculum, grade subjects and each subject's tree.
      final curriculum = await get('/school/me/curriculum');
      await batch([
        () => get('/school/continue-lesson?lang=$lang'),
        () => get('/school/review/count'),
        () => get('/school/review/due?lang=$lang'),
        () => get('/school/me/mastery?lang=$lang'),
        () => get('/school/grades?lang=$lang'),
      ]);
      final gradeId = curriculum is Map ? (curriculum['grade_id'] ?? curriculum['gradeId']) : null;
      if (gradeId != null) {
        final subjects = await get('/school/grades/$gradeId/subjects?lang=$lang');
        final subjectList = subjects is Map ? (subjects['subjects'] ?? subjects['data']) : subjects;
        if (subjectList is List) {
          await batch([
            for (final s in subjectList.take(15))
              if (s is Map && s['id'] != null) () => get('/school/grades/$gradeId/subjects/${s['id']}/tree?lang=$lang'),
          ]);
        }
        await get('/school/assessments?grade_id=$gradeId&lang=$lang');
      }

      await prefs.setInt(_stampKey, DateTime.now().millisecondsSinceEpoch);
    } finally {
      _running = false;
    }
  }
}
