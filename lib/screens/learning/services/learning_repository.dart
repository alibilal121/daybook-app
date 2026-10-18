import 'dart:convert';
import '../../../core/api/api_client.dart';
import '../../../core/auth/session_token_store.dart';
import '../../../core/cache/account_snapshot_cache.dart';
import '../../../core/db/offline_local_db.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/network/offline_read.dart';
import '../../../models/course.dart';
import '../../../models/exercise.dart';
import '../../../models/lesson.dart';
import '../../../models/unit.dart';

class LearningOfflineDb {
  LearningOfflineDb._();
  static Future<OfflineLocalDb>? _future;
  static Future<OfflineLocalDb> instance() => _future ??= OfflineLocalDb.open();
}

/// Indexes and full course headers remain navigable without a live request.
/// Explicit lesson content and media continue to use the download manifest.
class LearningRepository {
  LearningRepository(this._api, [this._connectivity]);
  final ApiClient _api;
  final ConnectivityService? _connectivity;
  Future<OfflineLocalDb> get _database => LearningOfflineDb.instance();
  bool get _offline => _connectivity?.isOnline == false;

  Future<List<T>> _index<T>({
    required Future<List<T>> Function() live,
    required Future<List<T>> Function() cached,
  }) =>
      readWithOfflineFallback<List<T>>(
        preferCache: _offline,
        fetchLive: live,
        readCached: () async {
          final rows = await cached();
          return rows.isEmpty ? null : rows;
        },
      );

  Future<List<Course>> getCourses() async {
    final db = await _database;
    return _index<Course>(
      cached: () async => (await db.getLearningCourses())
          .map(Course.fromJson)
          .where((c) => c.isLanguageCourse)
          .toList(),
      live: () async {
        final response = await _api.get('/learning/courses');
        final keys = <String, String>{};
        try {
          final en =
              await _api.get('/learning/courses', queryParams: {'lang': 'en'});
          for (final row in en.data as List) {
            keys[row['id'].toString()] = row['language'].toString();
          }
        } catch (_) {}
        final courses = (response.data as List)
            .map((row) {
              final value = Map<String, dynamic>.from(row as Map);
              final key = keys[value['id'].toString()];
              if (key != null) value['language'] = key;
              return Course.fromJson(value);
            })
            .where((c) => c.isLanguageCourse)
            .toList();
        await db.upsertLearningCourses(courses.map(_courseRow).toList());
        return courses;
      },
    );
  }

  Future<Map<String, dynamic>> getCourse(String courseId) async {
    final token = SessionTokenStore.instance.token;
    final key = 'learning:course:$courseId:${_api.currentLang}';
    return readWithOfflineFallback<Map<String, dynamic>>(
      preferCache: _offline,
      readCached: () async {
        final snapshot = await AccountSnapshotCache.read(key);
        if (snapshot is Map) return Map<String, dynamic>.from(snapshot);
        final db = await _database;
        final matches =
            (await db.getLearningCourses()).where((r) => r['id'] == courseId);
        return matches.isEmpty
            ? null
            : Map<String, dynamic>.from(matches.first);
      },
      fetchLive: () async {
        final response = await _api.get('/learning/courses/$courseId');
        final course = Map<String, dynamic>.from(response.data as Map);
        await AccountSnapshotCache.write(key, course, expectedToken: token);
        return course;
      },
    );
  }

  Future<List<Unit>> getUnits(String courseId) async {
    final db = await _database;
    return _index<Unit>(
      cached: () async =>
          (await db.getLearningUnits(courseId)).map(Unit.fromJson).toList(),
      live: () async {
        final response = await _api.get('/learning/courses/$courseId/units');
        final units = (response.data as List)
            .map((r) => Unit.fromJson(Map<String, dynamic>.from(r as Map)))
            .toList();
        await db.upsertLearningUnits(units.map(_unitRow).toList());
        return units;
      },
    );
  }

  Future<List<Lesson>> getLessons(String unitId) async {
    final db = await _database;
    return _index<Lesson>(
      cached: () async => (await db.getLearningLessonsIndex(unitId))
          .map(Lesson.fromJson)
          .toList(),
      live: () async {
        final response = await _api.get('/learning/units/$unitId/lessons');
        final lessons = (response.data as List)
            .map((r) => Lesson.fromJson(Map<String, dynamic>.from(r as Map)))
            .toList();
        await db.upsertLearningLessonsIndex(lessons.map(_lessonRow).toList());
        return lessons;
      },
    );
  }

  // ── Downloaded exercises ────────────────────────────────────────
  /// Returns exercises for [lessonId] from an explicit download, or `null`
  /// if that lesson was never downloaded (or the download isn't complete)
  /// — in which case the caller should fall back to its own live fetch.
  Future<List<Exercise>?> getDownloadedExercises(String lessonId) async {
    final db = await _database;
    final row = await db.getLearningDownload(lessonId);
    if (row == null || row['status'] != 'complete') return null;
    final raw = row['exercises_json'] as String?;
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((j) => Exercise.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  // ── Row builders (model → sqflite row) ──────────────────────────
  // Column names deliberately match the keys each model's fromJson()
  // already reads, so rows read back from sqflite can be passed straight
  // into `Course.fromJson`/`Unit.fromJson`/`Lesson.fromJson` unchanged.
  Map<String, dynamic> _courseRow(Course c) => {
        'id': c.id,
        'language': c.language,
        'name': c.name,
        'description': c.description,
        'icon': c.icon,
        'level': c.level,
        'image_url': c.imageUrl,
        'audio_url': c.audioUrl,
        'synced_at': DateTime.now().toIso8601String(),
      };

  Map<String, dynamic> _unitRow(Unit u) => {
        'id': u.id,
        'course_id': u.courseId,
        'title': u.title,
        'description': u.description,
        'order_number': u.orderNumber,
        'vocab_count': u.vocabCount,
        'illustration_url': u.illustrationUrl,
        'synced_at': DateTime.now().toIso8601String(),
      };

  Map<String, dynamic> _lessonRow(Lesson l) => {
        'id': l.id,
        'unit_id': l.unitId,
        'title': l.title,
        'description': l.description,
        'order_number': l.orderNumber,
        'type': l.type,
        'xp_reward': l.xpReward,
        'estimated_time': l.estimatedTime,
        'synced_at': DateTime.now().toIso8601String(),
      };
}
