import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Caches lesson data + pending completions for offline use.
class LessonCache {
  static const _lessonsKey = 'cache_lessons';
  static const _completedKey = 'cache_completed';
  static const _lastSyncKey = 'cache_last_sync';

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

  static Future<void> markCompleted(String lessonId, {int xp = 0}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_completedKey);
    final list = raw != null
        ? List<Map<String, dynamic>>.from(json.decode(raw))
        : <Map<String, dynamic>>[];
    list.removeWhere((e) => e['lessonId'] == lessonId);
    list.add({
      'lessonId': lessonId,
      'xp': xp,
      'completedAt': DateTime.now().toIso8601String(),
      'synced': false,
    });
    await prefs.setString(_completedKey, json.encode(list));
  }

  static Future<List<Map<String, dynamic>>> pendingCompletions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_completedKey);
    if (raw == null) return [];
    final list = List<Map<String, dynamic>>.from(json.decode(raw));
    return list.where((e) => e['synced'] != true).toList();
  }

  static Future<void> markSynced(String lessonId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_completedKey);
    if (raw == null) return;
    final list = List<Map<String, dynamic>>.from(json.decode(raw));
    for (final e in list) {
      if (e['lessonId'] == lessonId) e['synced'] = true;
    }
    await prefs.setString(_completedKey, json.encode(list));
  }

  static Future<Set<String>> completedIds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_completedKey);
    if (raw == null) return {};
    final list = List<Map<String, dynamic>>.from(json.decode(raw));
    return list.map<String>((e) => e['lessonId'] as String).toSet();
  }

  static Future<void> setLastSync(DateTime dt) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, dt.toIso8601String());
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lessonsKey);
    await prefs.remove(_completedKey);
    await prefs.remove(_lastSyncKey);
  }
}
