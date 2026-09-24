import 'dart:async';

import '../../../core/db/offline_local_db.dart';
import '../../../core/network/connectivity_service.dart';
import '../models/school_models.dart';
import 'school_api.dart';

/// A single, memoized [OfflineLocalDb] connection shared by every part of
/// the school offline stack ([SchoolRepository] and
/// [LessonDownloadManager]) — sqflite dedupes same-path opens internally,
/// but keeping one shared Future avoids racing the `onCreate` migration
/// from two call sites and keeps the "opened lazily on first use" contract
/// simple.
class SchoolOfflineDb {
  SchoolOfflineDb._();
  static Future<OfflineLocalDb>? _future;

  static Future<OfflineLocalDb> instance() =>
      _future ??= OfflineLocalDb.open();
}

/// Wraps [SchoolApi] with an offline-first cache backed by
/// [OfflineLocalDb]. Online: fetch live, write through to the curriculum
/// index tables, return live data (falling back to cache if the request
/// fails despite being "online"). Offline: read straight from the local
/// tables and reconstruct the same model shapes [SchoolProvider] already
/// expects.
///
/// For [getLesson] specifically: a fully-downloaded lesson
/// (`school_downloads.status == 'complete'`) is always preferred, even
/// when online — this avoids re-streaming media that's already on disk.
class SchoolRepository {
  SchoolRepository(this._api, this._connectivity);

  final SchoolApi _api;
  final ConnectivityService _connectivity;

  Future<OfflineLocalDb> get _db => SchoolOfflineDb.instance();

  bool get _online => _connectivity.isOnline;

  String get _nowIso => DateTime.now().toIso8601String();

  // ── Grades ──────────────────────────────────────────────────────
  Future<List<SchoolGrade>> listGrades(String lang) async {
    if (_online) {
      try {
        final rows = await _api.listGrades(lang);
        unawaited(_cacheGrades(rows, lang));
        return rows.map(SchoolGrade.fromJson).toList();
      } catch (_) {
        final cached = await _readGrades(lang);
        if (cached.isNotEmpty) return cached;
        rethrow;
      }
    }
    return _readGrades(lang);
  }

  Future<void> _cacheGrades(List<Map<String, dynamic>> rows, String lang) async {
    final db = await _db;
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < rows.length; i++) {
      final j = rows[i];
      out.add({
        'id': j['id'],
        'code': j['code'],
        'name': j['name'],
        'rank_order': (j['rank_order'] as num?)?.toInt() ?? i,
        'is_exam_year': (j['is_exam_year'] == true || j['is_exam_year'] == 1) ? 1 : 0,
        'lang': lang,
        'synced_at': _nowIso,
      });
    }
    await db.upsertGrades(out);
  }

  Future<List<SchoolGrade>> _readGrades(String lang) async {
    final db = await _db;
    final rows = await db.getGrades(lang: lang);
    return rows.map(SchoolGrade.fromJson).toList();
  }

  // ── Subjects ────────────────────────────────────────────────────
  Future<List<SchoolSubject>> listSubjects(String gradeId, String lang) async {
    if (_online) {
      try {
        final rows = await _api.listSubjects(gradeId, lang);
        unawaited(_cacheSubjects(rows, gradeId, lang));
        return rows.map(SchoolSubject.fromJson).toList();
      } catch (_) {
        final cached = await _readSubjects(gradeId, lang);
        if (cached.isNotEmpty) return cached;
        rethrow;
      }
    }
    return _readSubjects(gradeId, lang);
  }

  Future<void> _cacheSubjects(
      List<Map<String, dynamic>> rows, String gradeId, String lang) async {
    final db = await _db;
    final out = rows
        .map((j) => {
              'id': j['id'],
              'grade_id': gradeId,
              'code': j['code'],
              'name': j['name'],
              'color': j['color'],
              'lesson_count': (j['lesson_count'] as num?)?.toInt() ?? 0,
              'lang': lang,
              'synced_at': _nowIso,
            })
        .toList();
    await db.upsertSubjects(out);
  }

  Future<List<SchoolSubject>> _readSubjects(String gradeId, String lang) async {
    final db = await _db;
    final rows = await db.getSubjects(gradeId, lang: lang);
    return rows.map(SchoolSubject.fromJson).toList();
  }

  // ── Subject tree (terms → units → lessons) ─────────────────────
  Future<List<SchoolTerm>> subjectTree(
      String gradeId, String subjectId, String lang) async {
    if (_online) {
      try {
        final rows = await _api.subjectTree(gradeId, subjectId, lang);
        unawaited(_cacheSubjectTree(rows, subjectId, lang));
        return rows.map(SchoolTerm.fromJson).toList();
      } catch (_) {
        final cached = await _readSubjectTree(subjectId, lang);
        if (cached.isNotEmpty) return cached;
        rethrow;
      }
    }
    return _readSubjectTree(subjectId, lang);
  }

  Future<void> _cacheSubjectTree(
      List<Map<String, dynamic>> rows, String subjectId, String lang) async {
    final db = await _db;
    final termRows = <Map<String, dynamic>>[];
    final unitRows = <Map<String, dynamic>>[];
    final lessonRows = <Map<String, dynamic>>[];

    for (var ti = 0; ti < rows.length; ti++) {
      final t = rows[ti];
      final termId = t['id'].toString();
      termRows.add({
        'id': termId,
        'subject_id': subjectId,
        'name': t['name'],
        'rank_order': (t['rank_order'] as num?)?.toInt() ?? ti,
        'lang': lang,
        'synced_at': _nowIso,
      });

      final units = (t['units'] as List?) ?? const [];
      for (var ui = 0; ui < units.length; ui++) {
        final u = Map<String, dynamic>.from(units[ui] as Map);
        final unitId = u['id'].toString();
        unitRows.add({
          'id': unitId,
          'term_id': termId,
          'code': u['code'],
          'title': u['title'],
          'lesson_count': (u['lesson_count'] as num?)?.toInt() ?? 0,
          'done_count': (u['done_count'] as num?)?.toInt() ?? 0,
          'in_progress_count': (u['in_progress_count'] as num?)?.toInt() ?? 0,
          'unit_progress': (u['unit_progress'] as num?)?.toDouble() ?? 0,
          'rank_order': (u['rank_order'] as num?)?.toInt() ?? ui,
          'lang': lang,
          'synced_at': _nowIso,
        });

        final lessons = (u['lessons'] as List?) ?? const [];
        for (var li = 0; li < lessons.length; li++) {
          final l = Map<String, dynamic>.from(lessons[li] as Map);
          lessonRows.add({
            'id': l['id'],
            'unit_id': unitId,
            'code': l['code'],
            'title': l['title'],
            'summary': l['summary'],
            'estimated_minutes': (l['estimated_minutes'] as num?)?.toInt() ?? 10,
            'item_count': (l['item_count'] as num?)?.toInt() ?? 0,
            'block_count': (l['block_count'] as num?)?.toInt() ?? 0,
            'exercise_block_count': (l['exercise_block_count'] as num?)?.toInt() ?? 0,
            'has_custom_layout': (l['has_custom_layout'] == true ||
                    l['has_custom_layout'] == 1 ||
                    l['has_custom_layout'] == '1')
                ? 1
                : 0,
            'answered_count': (l['answered_count'] as num?)?.toInt() ?? 0,
            'progress_status': l['progress_status'] ?? 'new',
            'progress_pct': (l['progress_pct'] as num?)?.toDouble() ?? 0,
            'last_answered_at': l['last_answered_at'],
            'rank_order': li,
            'lang': lang,
            'synced_at': _nowIso,
          });
        }
      }
    }

    await db.upsertTerms(termRows);
    await db.upsertUnits(unitRows);
    await db.upsertLessonsIndex(lessonRows);
  }

  Future<List<SchoolTerm>> _readSubjectTree(String subjectId, String lang) async {
    final db = await _db;
    final termRowsRaw = await db.getTerms(subjectId, lang: lang);
    final terms = <SchoolTerm>[];
    for (final tr in termRowsRaw) {
      final termId = tr['id'] as String;
      final unitRowsRaw = await db.getUnits(termId, lang: lang);
      final units = <SchoolUnit>[];
      for (final ur in unitRowsRaw) {
        final unitId = ur['id'] as String;
        final lessonRowsRaw = await db.getLessonsIndex(unitId, lang: lang);
        final lessons = lessonRowsRaw.map(_lessonFromIndexRow).toList();
        units.add(SchoolUnit(
          id: unitId,
          code: ur['code'] as String? ?? '',
          title: ur['title'] as String? ?? '',
          lessons: lessons,
          lessonCount: (ur['lesson_count'] as num?)?.toInt() ?? lessons.length,
          doneCount: (ur['done_count'] as num?)?.toInt() ?? 0,
          inProgressCount: (ur['in_progress_count'] as num?)?.toInt() ?? 0,
          unitProgress: (ur['unit_progress'] as num?)?.toDouble() ?? 0,
        ));
      }
      terms.add(SchoolTerm(
        id: termId,
        name: tr['name'] as String? ?? '',
        units: units,
      ));
    }
    return terms;
  }

  SchoolLesson _lessonFromIndexRow(Map<String, dynamic> r) => SchoolLesson(
        id: r['id'] as String,
        code: r['code'] as String? ?? '',
        title: r['title'] as String? ?? '',
        summary: r['summary'] as String?,
        estimatedMinutes: (r['estimated_minutes'] as num?)?.toInt() ?? 10,
        itemCount: (r['item_count'] as num?)?.toInt() ?? 0,
        blockCount: (r['block_count'] as num?)?.toInt() ?? 0,
        exerciseBlockCount: (r['exercise_block_count'] as num?)?.toInt() ?? 0,
        answeredCount: (r['answered_count'] as num?)?.toInt() ?? 0,
        progressStatus: r['progress_status'] as String? ?? 'new',
        progressPct: (r['progress_pct'] as num?)?.toDouble() ?? 0,
        hasCustomLayout: r['has_custom_layout'] == 1,
        lastAnsweredAt: r['last_answered_at'] != null
            ? DateTime.tryParse(r['last_answered_at'].toString())
            : null,
      );

  // ── Lesson detail ───────────────────────────────────────────────
  /// Always prefers a fully-downloaded lesson over the network, even when
  /// online, so already-saved media/content isn't re-streamed.
  Future<SchoolLessonDetail> getLesson(String lessonId, String lang) async {
    final db = await _db;
    final downloaded = await db.getDownload(lessonId, lang: lang);
    // 'complete' = content + all media on disk. 'unsupported' = content on
    // disk but the only media found was an un-downloadable YouTube video —
    // still perfectly usable offline for everything but that video.
    final isUsable = downloaded != null &&
        (downloaded['status'] == 'complete' || downloaded['status'] == 'unsupported') &&
        downloaded['content_json'] != null;

    if (isUsable) {
      return _lessonFromDownloadRow(downloaded);
    }

    if (_online) {
      try {
        final row = await _api.getLesson(lessonId, lang);
        return SchoolLessonDetail.fromJson(row);
      } catch (_) {
        if (downloaded != null && downloaded['content_json'] != null) {
          return _lessonFromDownloadRow(downloaded);
        }
        rethrow;
      }
    }

    if (downloaded != null && downloaded['content_json'] != null) {
      return _lessonFromDownloadRow(downloaded);
    }
    throw StateError('Lesson $lessonId is not available offline.');
  }

  SchoolLessonDetail _lessonFromDownloadRow(Map<String, dynamic> row) {
    final synthetic = <String, dynamic>{
      'id': row['lesson_id'],
      'title': row['title'],
      'content_json': row['content_json'],
      'not_published': false,
      'items': const [],
    };
    return SchoolLessonDetail.fromJson(synthetic);
  }
}
