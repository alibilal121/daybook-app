import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opportunistic content cache for language-course exercises: whatever was
/// last fetched live gets cached here too, so `LearningProvider.loadExercises`
/// still has *something* to show if a lesson wasn't explicitly downloaded
/// via `CourseDownloadManager` and the network call fails.
///
/// This is a fallback, not the primary offline story — a lesson someone
/// downloaded on purpose is served from `OfflineLocalDb`
/// (`learning_downloads`) first; this only kicks in for lessons seen once
/// while online but never explicitly saved for offline use.
class LessonCache {
  static const _lessonsKey = 'cache_lessons';

  static Future<void> saveLesson(
      String lessonId, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lessonsKey);
    final map = raw != null
        ? Map<String, dynamic>.from(json.decode(raw))
        : <String, dynamic>{};
    map[lessonId] = {
      'data': data,
      'cachedAt': DateTime.now().toIso8601String(),
    };
    await prefs.setString(_lessonsKey, json.encode(map));
    debugPrint('💾 Cached lesson $lessonId');
  }

  static Future<Map<String, dynamic>?> getLesson(String lessonId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lessonsKey);
    if (raw == null) return null;
    final map = Map<String, dynamic>.from(json.decode(raw));
    final entry = map[lessonId];
    if (entry == null) return null;
    return Map<String, dynamic>.from(entry['data']);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lessonsKey);
  }
}
