import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/db/offline_local_db.dart';
import '../../../core/network/connectivity_service.dart';
import '../models/school_models.dart';
import 'school_api.dart';
import 'school_offline_access.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/session_token_store.dart';
import '../../../core/cache/account_snapshot_cache.dart';
import '../../../core/network/offline_read.dart';

/// Prefer a validated download when offline; otherwise ask for the current lesson.
/// The caller provides an offline fallback only after validating a bounded
/// Pro entitlement. Never bypass an HTTP denial with cached content.
Future<SchoolLessonDetail> fetchSchoolLessonWithOfflineFallback({
  required Future<Map<String, dynamic>> Function() fetchLive,
  SchoolLessonDetail Function()? authorizedOfflineFallback,
  bool preferCache = false,
}) async {
  if (preferCache && authorizedOfflineFallback != null) {
    return authorizedOfflineFallback();
  }
  late final Map<String, dynamic> row;
  try {
    row = await fetchLive().timeout(const Duration(seconds: 8));
  } catch (error) {
    if (error is ApiException && error.statusCode != null) rethrow;
    if (authorizedOfflineFallback != null) {
      return authorizedOfflineFallback();
    }
    rethrow;
  }
  // Keep decoding outside the network catch; malformed lesson data should
  // surface as a data error, never silently show old content.
  return SchoolLessonDetail.fromJson(row);
}

/// Catalog reads always try the API, even if the reachability hint is stale.
/// Permission errors and malformed responses must not be hidden by a cache.
Future<List<T>> fetchSchoolCatalogWithOfflineFallback<T>({
  required Future<List<T>> Function() fetchLive,
  required Future<List<T>> Function() readCached,
  bool allowCached = true,
  bool preferCache = false,
}) async {
  return readWithOfflineFallback<List<T>>(
    preferCache: preferCache && allowCached,
    fetchLive: fetchLive,
    readCached: () async {
      if (!allowCached) return null;
      final values = await readCached();
      return values.isEmpty ? null : values;
    },
  );
}

/// Namespace the existing index tables without touching downloaded lessons.
/// Old, unscoped cache entries cannot be mistaken for this grade or branch.
String schoolCatalogScope(String gradeId,
        {String? subjectId, String? branchId}) =>
    jsonEncode(['school-v2', gradeId, subjectId, branchId]);

/// A single, memoized [OfflineLocalDb] connection shared by every part of
/// the school offline stack ([SchoolRepository] and
/// [LessonDownloadManager]) — sqflite dedupes same-path opens internally,
/// but keeping one shared Future avoids racing the `onCreate` migration
/// from two call sites and keeps the "opened lazily on first use" contract
/// simple.
class SchoolOfflineDb {
  SchoolOfflineDb._();
  static Future<OfflineLocalDb>? _future;

  static Future<OfflineLocalDb> instance() => _future ??= OfflineLocalDb.open();
}

/// Wraps [SchoolApi] with a curriculum cache backed by
/// [OfflineLocalDb]. Online: fetch live, write through to the curriculum
/// index tables, return live data (falling back to cache if the request
/// fails despite being "online"). Offline: read straight from the local
/// tables and reconstruct the same model shapes [SchoolProvider] already
/// expects.
///
/// For subjects, subject trees and [getLesson]: attempt the live request
/// regardless of the reachability probe, which can temporarily say offline
/// even while the API is reachable. Use downloaded Pro content only as an
/// offline fallback when a valid account-scoped lease permits it.
class SchoolRepository {
  SchoolRepository(this._api, this._connectivity);

  final SchoolApi _api;
  final ConnectivityService _connectivity;

  Future<OfflineLocalDb> get _db => SchoolOfflineDb.instance();

  bool get _online => _connectivity.isOnline;

  String get _nowIso => DateTime.now().toIso8601String();

  Future<Map<String, dynamic>?> myCurriculum(String lang,
      {bool allowCached = true}) async {
    final token = SessionTokenStore.instance.token;
    final snapshot = await readWithOfflineFallback<Map<String, dynamic>>(
      preferCache: !_online && allowCached,
      readCached: () async {
        if (!allowCached) return null;
        final saved =
            await AccountSnapshotCache.read('school:curriculum:$lang');
        return saved is Map ? Map<String, dynamic>.from(saved) : null;
      },
      fetchLive: () async {
        final value = {'curriculum': await _api.myCurriculum()};
        await AccountSnapshotCache.write('school:curriculum:$lang', value,
            expectedToken: token);
        return value;
      },
    );
    final value = snapshot['curriculum'];
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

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

  Future<void> _cacheGrades(
      List<Map<String, dynamic>> rows, String lang) async {
    final db = await _db;
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < rows.length; i++) {
      final j = rows[i];
      out.add({
        'id': j['id'],
        'code': j['code'],
        'name': j['name'],
        'rank_order': (j['rank_order'] as num?)?.toInt() ?? i,
        'is_exam_year':
            (j['is_exam_year'] == true || j['is_exam_year'] == 1) ? 1 : 0,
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
  Future<List<SchoolSubject>> listSubjects(String gradeId, String lang,
      {String? branchId, bool allowCached = true}) {
    final scope = schoolCatalogScope(gradeId, branchId: branchId);
    return fetchSchoolCatalogWithOfflineFallback(
      allowCached: allowCached,
      preferCache: !_online,
      fetchLive: () async {
        final token = SessionTokenStore.instance.token;
        final rows = await _api.listSubjects(gradeId, lang);
        await AccountSnapshotCache.write('school:subjects:$scope:$lang', rows,
            expectedToken: token);
        final subjects = rows.map(SchoolSubject.fromJson).toList();
        await _cacheSubjects(rows, scope, lang).catchError((Object error) {
          debugPrint('[school-cache] could not save subjects: $error');
        });
        return subjects;
      },
      readCached: () => _readSubjects(scope, lang),
    );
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
    final snapshot =
        await AccountSnapshotCache.read('school:subjects:$gradeId:$lang');
    if (snapshot is List) {
      return snapshot
          .map((row) =>
              SchoolSubject.fromJson(Map<String, dynamic>.from(row as Map)))
          .toList();
    }
    final rows = await db.getSubjects(gradeId, lang: lang);
    return rows.map(SchoolSubject.fromJson).toList();
  }

  // ── Subject tree (terms → units → lessons) ─────────────────────
  Future<List<SchoolTerm>> subjectTree(
      String gradeId, String subjectId, String lang) {
    final scope = schoolCatalogScope(gradeId, subjectId: subjectId);
    return fetchSchoolCatalogWithOfflineFallback(
      preferCache: !_online,
      fetchLive: () async {
        final token = SessionTokenStore.instance.token;
        final rows = await _api.subjectTree(gradeId, subjectId, lang);
        await AccountSnapshotCache.write('school:tree:$scope:$lang', rows,
            expectedToken: token);
        final terms = rows.map(SchoolTerm.fromJson).toList();
        unawaited(
            _cacheSubjectTree(rows, scope, lang).catchError((Object error) {
          debugPrint('[school-cache] could not save lesson index: $error');
        }));
        return terms;
      },
      readCached: () async {
        final raw = await AccountSnapshotCache.read('school:tree:$scope:$lang');
        if (raw is List) {
          return raw
              .map((e) =>
                  SchoolTerm.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
        return _readSubjectTree(scope, lang);
      },
    );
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
            'estimated_minutes':
                (l['estimated_minutes'] as num?)?.toInt() ?? 10,
            'item_count': (l['item_count'] as num?)?.toInt() ?? 0,
            'block_count': (l['block_count'] as num?)?.toInt() ?? 0,
            'exercise_block_count':
                (l['exercise_block_count'] as num?)?.toInt() ?? 0,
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

  Future<List<SchoolTerm>> cachedSubjectTree(
      String gradeId, String subjectId, String lang) async {
    final scope = schoolCatalogScope(gradeId, subjectId: subjectId);
    final raw = await AccountSnapshotCache.read('school:tree:$scope:$lang');
    if (raw is List) {
      return raw
          .map((e) => SchoolTerm.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return _readSubjectTree(scope, lang);
  }

  Future<List<SchoolTerm>> _readSubjectTree(
      String subjectId, String lang) async {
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
  /// Fetch the published version directly; a reachability probe is not an
  /// authorization decision and must never prevent attempting a lesson.
  Future<SchoolLessonDetail> getLesson(String lessonId, String lang) async {
    final db = await _db;
    final downloaded = await db.getDownload(lessonId, lang: lang);
    // 'complete' = content + all media on disk. 'unsupported' = content on
    // disk but the only media found was an un-downloadable YouTube video —
    // still perfectly usable offline for everything but that video.
    final isUsable = downloaded != null &&
        (downloaded['status'] == 'complete' ||
            downloaded['status'] == 'unsupported') &&
        downloaded['content_json'] != null;

    // Cached School lessons belong to the Pro offline capability, not to
    // the public free tier. When online, validate membership again before
    // using a cached lesson; an HTTP 403 must never fall back to cached data.
    var cacheAllowed = false;
    if (isUsable || (downloaded?['content_json'] != null)) {
      cacheAllowed = await SchoolOfflineAccess.allowed();
      if (_online && cacheAllowed) {
        try {
          final fresh = await _api.offlineAccess();
          await SchoolOfflineAccess.update(fresh);
          cacheAllowed = fresh['can_download'] == true;
        } catch (e) {
          // Only connection failures permit fallback to an unexpired lease.
          if (e is ApiException && e.statusCode != null) {
            cacheAllowed = false;
          }
        }
      }
    }

    if (!_online && isUsable && !cacheAllowed) {
      throw ApiException('Offline access needs renewal',
          code: 'OFFLINE_ACCESS_EXPIRED');
    }

    // Do not trust the reachability probe to decide if the lesson API is
    // reachable. A false negative previously blocked every new lesson.
    return fetchSchoolLessonWithOfflineFallback(
      preferCache: !_online,
      fetchLive: () => _api.getLesson(lessonId, lang),
      authorizedOfflineFallback: isUsable && cacheAllowed
          ? () => _lessonFromDownloadRow(downloaded)
          : null,
    );
  }

  SchoolLessonDetail _lessonFromDownloadRow(Map<String, dynamic> row) {
    final content = jsonDecode(row['content_json'] as String);
    final metadata = content is Map ? content['_offlineLesson'] : null;
    final synthetic = <String, dynamic>{
      'id': row['lesson_id'],
      'title': row['title'],
      'content_json': row['content_json'],
      'not_published': false,
      'items': metadata is Map ? metadata['items'] ?? const [] : const [],
      if (metadata is Map) 'summary': metadata['summary'],
    };
    return SchoolLessonDetail.fromJson(synthetic);
  }
}
