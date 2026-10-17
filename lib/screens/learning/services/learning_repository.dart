import 'dart:convert';

import '../../../core/api/api_client.dart';
import '../../../core/db/offline_local_db.dart';
import '../../../models/course.dart';
import '../../../models/exercise.dart';
import '../../../models/lesson.dart';
import '../../../models/unit.dart';

/// A single, memoized [OfflineLocalDb] connection shared by every part of
/// the learning offline stack ([LearningRepository], [CourseDownloadManager],
/// [LearningProvider]) — mirrors `SchoolOfflineDb` (school_repository.dart):
/// keeping one shared Future avoids racing the `onCreate` migration from
/// multiple call sites.
class LearningOfflineDb {
  LearningOfflineDb._();
  static Future<OfflineLocalDb>? _future;

  static Future<OfflineLocalDb> instance() => _future ??= OfflineLocalDb.open();
}

/// Wraps course/unit/lesson-list reads for the "learn language" feature
/// (`lib/screens/learning/` — courses → units → lessons → exercises) with
/// online write-through + offline read-from-cache against the
/// `learning_courses` / `learning_units` / `learning_lessons_index` tables
/// in [OfflineLocalDb].
///
/// This is additive to, and independent of, `LessonCache`
/// (`lib/core/cache/`), which only opportunistically caches exercise
/// *content* for lessons never explicitly downloaded — see its own doc
/// comment. Lesson-completion/answer-submit offline queuing lives in
/// `pending_writes` (feature `learning`), replayed by `LearningSyncRunner`.
///
/// [getDownloadedExercises] is the read side of the explicit pre-download
/// path built by `CourseDownloadManager` (see course_download_manager.dart):
/// it returns exercises for a lesson only once that lesson has been fully
/// downloaded, and is checked by `LearningProvider.loadExercises` *before*
/// its existing live-fetch + `LessonCache` fallback.
class LearningRepository {
  LearningRepository(this._api);

  final ApiClient _api;

  Future<OfflineLocalDb> get _database => LearningOfflineDb.instance();

  // ── Courses ──────────────────────────────────────────────────────
  Future<List<Course>> getCourses() async {
    final db = await _database;
    try {
      final res = await _api.get('/learning/courses');
      // `language` is translated with the app language; the English name is the
      // stable key the app stores (learning_lang) and matches on, so keep that.
      final keys = <String, String>{};
      try {
        final en =
            await _api.get('/learning/courses', queryParams: {'lang': 'en'});
        for (final j in (en.data as List)) {
          keys[j['id'].toString()] = j['language'].toString();
        }
      } catch (_) {}
      final list = (res.data as List).map((j) {
        final m = Map<String, dynamic>.from(j as Map);
        final key = keys[m['id'].toString()];
        if (key != null) m['language'] = key;
        return Course.fromJson(m);
      }).toList();
      final languageCourses =
          list.where((course) => course.isLanguageCourse).toList();
      await db.upsertLearningCourses(languageCourses.map(_courseRow).toList());
      return languageCourses;
    } catch (e) {
      final rows = await db.getLearningCourses();
      if (rows.isNotEmpty) {
        return rows
            .map((r) => Course.fromJson(r))
            .where((course) => course.isLanguageCourse)
            .toList();
      }
      rethrow;
    }
  }

  // ── Units ────────────────────────────────────────────────────────
  Future<List<Unit>> getUnits(String courseId) async {
    final db = await _database;
    try {
      final res = await _api.get('/learning/courses/$courseId/units');
      final list = (res.data as List)
          .map((j) => Unit.fromJson(j as Map<String, dynamic>))
          .toList();
      await db.upsertLearningUnits(list.map(_unitRow).toList());
      return list;
    } catch (e) {
      final rows = await db.getLearningUnits(courseId);
      if (rows.isNotEmpty) {
        return rows.map((r) => Unit.fromJson(r)).toList();
      }
      rethrow;
    }
  }

  // ── Lessons ──────────────────────────────────────────────────────
  Future<List<Lesson>> getLessons(String unitId) async {
    final db = await _database;
    try {
      final res = await _api.get('/learning/units/$unitId/lessons');
      final list = (res.data as List)
          .map((j) => Lesson.fromJson(j as Map<String, dynamic>))
          .toList();
      await db.upsertLearningLessonsIndex(list.map(_lessonRow).toList());
      return list;
    } catch (e) {
      final rows = await db.getLearningLessonsIndex(unitId);
      if (rows.isNotEmpty) {
        return rows.map((r) => Lesson.fromJson(r)).toList();
      }
      rethrow;
    }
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
