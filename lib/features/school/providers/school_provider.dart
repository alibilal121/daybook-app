import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/session_token_store.dart';
import '../../../core/db/offline_local_db.dart';
import '../../../core/network/connectivity_service.dart';
import '../services/school_api.dart';
import '../services/school_repository.dart';
import '../services/school_sync_runner.dart';
import '../models/school_models.dart';
import '../../../core/cache/account_snapshot_cache.dart';
import '../../../core/network/offline_read.dart';
import '../../../core/auth/active_account.dart';

class SchoolProvider extends ChangeNotifier {
  SchoolProvider(this.api, ConnectivityService connectivity)
      : _api = SchoolApi(api),
        _repo = SchoolRepository(SchoolApi(api), connectivity),
        _connectivity = connectivity {
    SchoolSyncRunner.instance.init(api: _api, connectivity: connectivity);
    // Fire-and-forget: drain anything left queued from a previous offline
    // session immediately, don't wait for a fresh online transition (the
    // device may already have been online this whole time).
    SchoolSyncRunner.instance.syncPending();
  }

  final ApiClient api;
  final SchoolApi _api;
  final SchoolRepository _repo;
  final ConnectivityService _connectivity;

  Future<OfflineLocalDb> get _db => SchoolOfflineDb.instance();

  /// True when [error] came from the server rejecting the request outright
  /// (4xx, other than 401 which the API client already handles as a
  /// sign-out) — retrying it later without changing anything would just
  /// fail again, so it must NOT be queued for offline replay.
  bool _isPermanentApiError(Object error) {
    if (error is! ApiException) return false;
    final status = error.statusCode;
    return status != null && status >= 400 && status < 500 && status != 401;
  }

  // Curriculum
  Map<String, dynamic>? _curriculum;
  List<SchoolGrade> _grades = [];
  List<SchoolSubject> _subjects = [];
  bool _loading = false;
  String? _error;
  int _loadGeneration = 0;

  // Review count (badge)
  int _reviewDue = 0;

  Map<String, dynamic>? get curriculum => _curriculum;
  List<SchoolGrade> get grades => _grades;
  List<SchoolSubject> get subjects => _subjects;
  bool get loading => _loading;
  String? get error => _error;
  int get reviewDue => _reviewDue;
  bool get isEnrolled => _curriculum?['grade_id'] != null;

  /// Invalidate account-specific curriculum before another user signs in.
  void clearSession() {
    ++_loadGeneration;
    _curriculum = null;
    _grades = [];
    _subjects = [];
    _reviewDue = 0;
    _loading = false;
    _error = null;
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────
  Future<void> load({String lang = 'en', bool allowCached = true}) async {
    final generation = ++_loadGeneration;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final curriculum =
          await _repo.myCurriculum(lang, allowCached: allowCached);
      if (generation != _loadGeneration) return;
      var subjects = <SchoolSubject>[];
      var grades = <SchoolGrade>[];
      var reviewDue = 0;
      if (curriculum?['grade_id'] != null) {
        final gradeId = curriculum!['grade_id'] as String;
        subjects = await _repo.listSubjects(gradeId, lang,
            branchId: curriculum['branch_id']?.toString(),
            allowCached: allowCached);
        if (generation != _loadGeneration) return;
        try {
          if (_connectivity.isOnline) {
            reviewDue =
                await _api.reviewCount().timeout(const Duration(seconds: 3));
          }
        } catch (_) {}
      } else {
        grades = await _repo.listGrades(lang);
      }
      if (generation != _loadGeneration) return;
      // Commit one consistent curriculum/subjects snapshot. A slower request
      // for the old stage must never overwrite a newer selection.
      _curriculum = curriculum;
      _subjects = subjects;
      _grades = grades;
      _reviewDue = reviewDue;
    } catch (e) {
      if (generation != _loadGeneration) return;
      _subjects = [];
      _grades = [];
      _reviewDue = 0;
      _error = e.toString();
    } finally {
      if (generation == _loadGeneration) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> enroll(String gradeId,
      {String? branchId, String lang = 'en'}) async {
    await _api.enroll(gradeId, branchId: branchId);
    // Saving the stage invalidates the old in-memory catalog immediately.
    // If refresh fails, show the load error rather than stale books.
    _curriculum = null;
    _subjects = [];
    _grades = [];
    _reviewDue = 0;
    await load(lang: lang, allowCached: false);
  }

  @override
  void dispose() {
    _loadGeneration++;
    super.dispose();
  }

  Future<List<SchoolTerm>> loadSubjectTree(
      String gradeId, String subjectId, String lang) async {
    return _repo.subjectTree(gradeId, subjectId, lang);
  }

  Future<List<SchoolTerm>> cachedSubjectTree(
          String gradeId, String subjectId, String lang) =>
      _repo.cachedSubjectTree(gradeId, subjectId, lang);

  Future<SchoolLessonDetail> loadLesson(String lessonId, String lang) async {
    final parsed = await _repo.getLesson(lessonId, lang);
    debugPrint('[SchoolProvider.loadLesson] parsed → '
        'id=${parsed.id} title="${parsed.title}" '
        'blocks=${parsed.blocks.length} items=${parsed.items.length} '
        'notPublished=${parsed.notPublished} '
        'hasBlocks=${parsed.hasBlocks}');
    if (parsed.blocks.isNotEmpty) {
      final types = <String, int>{};
      for (final b in parsed.blocks) {
        types[b.type] = (types[b.type] ?? 0) + 1;
      }
      debugPrint('[SchoolProvider.loadLesson] block types: $types');
      // First block — full dump so we see props shape
      final first = parsed.blocks.first;
      debugPrint('[SchoolProvider.loadLesson] first block: '
          'id=${first.id} type=${first.type} props=${first.props}');
    }
    return parsed;
  }

  /// Online: replays live. Offline (or on a transient failure — timeout,
  /// no connection): queues the finish for [SchoolSyncRunner] to replay
  /// later and returns a synthetic `{offline_pending: true}` result so the
  /// lesson-complete screen still shows instead of an error — the learner
  /// doesn't lose the work they just did. A permanent server rejection
  /// (4xx, not 401) is rethrown as-is; retrying it unchanged later
  /// wouldn't help.
  Future<Map<String, dynamic>> finishLesson(String lessonId) async {
    final originalToken = SessionTokenStore.instance.token;
    final payload = <String, dynamic>{'lesson_id': lessonId};
    if (_connectivity.isOnline) {
      try {
        return await _api.finishLesson(lessonId);
      } catch (e) {
        if (_isPermanentApiError(e)) rethrow;
        return _queueSchoolWrite(
            opType: 'finish_lesson',
            payload: payload,
            ambiguousOutcome: true,
            expectedSessionToken: originalToken);
      }
    }
    return _queueSchoolWrite(
        opType: 'finish_lesson',
        payload: payload,
        expectedSessionToken: originalToken);
  }

  Future<Map<String, dynamic>> _queueSchoolWrite({
    required String opType,
    required Map<String, dynamic> payload,
    required String? expectedSessionToken,
    bool ambiguousOutcome = false,
  }) async {
    final db = await _db;
    await db.enqueueWrite(
        feature: 'school',
        opType: opType,
        payload: payload,
        ambiguousOutcome: ambiguousOutcome,
        expectedSessionToken: expectedSessionToken);
    return {
      'offline_pending': true,
      if (ambiguousOutcome && opType != 'block_answer')
        'needs_reconciliation': true,
    };
  }

  /// Same offline-queue treatment as [finishLesson] — a dropped answer
  /// save while offline used to just show a "retry" snackbar with no
  /// persistence if the app closed first; now it's queued for real.
  Future<void> saveBlockAnswer(
    String lessonId,
    String blockId, {
    required bool isCorrect,
    required Map<String, dynamic> answerJson,
  }) async {
    final originalToken = SessionTokenStore.instance.token;
    final payload = <String, dynamic>{
      'lesson_id': lessonId,
      'block_id': blockId,
      'is_correct': isCorrect,
      'answer_json': answerJson,
    };
    if (_connectivity.isOnline) {
      try {
        await _api.saveBlockAnswer(lessonId, blockId,
            isCorrect: isCorrect, answerJson: answerJson);
        return;
      } catch (e) {
        if (_isPermanentApiError(e)) rethrow;
        await _queueSchoolWrite(
            opType: 'block_answer',
            payload: payload,
            expectedSessionToken: originalToken);
        return;
      }
    }
    await _queueSchoolWrite(
        opType: 'block_answer',
        payload: payload,
        expectedSessionToken: originalToken);
  }

  Future<List<Map<String, dynamic>>> getBlockAnswers(String lessonId) async {
    final token = SessionTokenStore.instance.token;
    final key = 'school:answers:$lessonId';
    final cached = await AccountSnapshotCache.read(key);
    var rows = cached is List
        ? cached
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    if (_connectivity.isOnline) {
      try {
        final response = await api
            .get('/school/lessons/$lessonId/block-answers')
            .timeout(const Duration(seconds: 3));
        rows = (response.data as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        await AccountSnapshotCache.write(key, rows, expectedToken: token);
      } catch (error) {
        if (!isOfflineReadFailure(error)) rethrow;
      }
    }
    // A queued local answer is newer than the last server snapshot.
    final owner = await ActiveAccount.userId();
    if (owner != null) {
      final db = await _db;
      final pending =
          await db.getPendingWrites(feature: 'school', ownerUserId: owner);
      final byBlock = {for (final row in rows) row['block_id'].toString(): row};
      for (final write in pending) {
        if (write['op_type'] != 'block_answer') continue;
        final payload = jsonDecode(write['payload_json'] as String) as Map;
        if (payload['lesson_id'] == lessonId) {
          byBlock[payload['block_id'].toString()] =
              Map<String, dynamic>.from(payload);
        }
      }
      rows = byBlock.values.toList();
    }
    return rows;
  }

  Future<List<Map<String, dynamic>>> listAssessments(
          String gradeId, String lang) =>
      _api.listAssessments(gradeId, lang);
  Future<Map<String, dynamic>> startAssessment(String assessmentId) =>
      _api.startAssessment(assessmentId);
  Future<Map<String, dynamic>> getAttempt(String attemptId, String lang) =>
      _api.getAttempt(attemptId, lang);
  Future<Map<String, dynamic>> submitAttempt(
          String attemptId, List<Map<String, dynamic>> answers) =>
      _api.submitAttempt(attemptId, answers);

  Future<List<Map<String, dynamic>>> myAssessmentHistory({int limit = 20}) =>
      _api.myAssessmentHistory(limit: limit);

  Future<Map<String, dynamic>> skillDetail(String skillId, String lang) =>
      _api.skillDetail(skillId, lang);

  /// Adaptive-difficulty telemetry — never worth surfacing an error for,
  /// but worth not losing either, so a failed/offline attempt is queued
  /// best-effort rather than silently dropped.
  Future<void> logAttempt(Map<String, dynamic> body) async {
    final originalToken = SessionTokenStore.instance.token;
    var ambiguousOutcome = false;
    if (_connectivity.isOnline) {
      try {
        await _api.logAttempt(body);
        return;
      } catch (_) {
        ambiguousOutcome = true;
      }
    }
    try {
      await _queueSchoolWrite(
          opType: 'log_attempt',
          payload: body,
          ambiguousOutcome: ambiguousOutcome,
          expectedSessionToken: originalToken);
    } catch (_) {}
  }

  Future<List<SchoolMastery>> loadMastery(String lang) async {
    final rows = await _api.myMastery(lang);
    return rows.map(SchoolMastery.fromJson).toList();
  }

  Future<List<SchoolReviewItem>> loadReviewDue(String lang) async {
    final rows = await _api.reviewDue(lang);
    return rows.map(SchoolReviewItem.fromJson).toList();
  }

  Future<List<SchoolItem>> loadNextItems(String skillId, String lang,
      {int limit = 10}) async {
    final rows = await _api.nextItems(skillId, lang, limit: limit);
    return rows.map(SchoolItem.fromJson).toList();
  }
}
