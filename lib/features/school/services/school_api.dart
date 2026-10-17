import 'package:flutter/foundation.dart';
import '../../../core/api/api_client.dart';

/// HTTP client for the /school/* student endpoints.
/// Query params are inlined as strings — works with any HTTP wrapper.
class SchoolApi {
  SchoolApi(this.api);
  final ApiClient api;

  Future<List<Map<String, dynamic>>> listGrades(String lang) async {
    final r = await api.get('/school/grades?lang=$lang');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<List<Map<String, dynamic>>> listSubjects(
      String gradeId, String lang) async {
    final r = await api.get('/school/grades/$gradeId/subjects?lang=$lang');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<List<Map<String, dynamic>>> subjectTree(
      String gradeId, String subjectId, String lang) async {
    final r = await api
        .get('/school/grades/$gradeId/subjects/$subjectId/tree?lang=$lang');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  /// Server-verified Pro permission before saving School lessons offline.
  Future<Map<String, dynamic>> offlineAccess() async {
    final response = await api.get('/school/offline-access');
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> getLesson(String lessonId, String lang) async {
    final path = '/school/lessons/$lessonId?lang=$lang';
    debugPrint('[SchoolApi.getLesson] → GET $path');
    final r = await api.get(path);
    debugPrint('[SchoolApi.getLesson] ← status=${r.statusCode}');
    final data = r.data;
    if (data is Map) {
      final m = Map<String, dynamic>.from(data);
      debugPrint('[SchoolApi.getLesson] top-level keys: ${m.keys.toList()}');
      final cj = m['content_json'];
      final cjp = m['content_json_published'];
      debugPrint('[SchoolApi.getLesson] content_json: '
          'type=${cj.runtimeType} len=${(cj is String) ? cj.length : "n/a"}');
      debugPrint('[SchoolApi.getLesson] content_json_published: '
          'type=${cjp.runtimeType} len=${(cjp is String) ? cjp.length : "n/a"}');
      final items = m['items'];
      debugPrint('[SchoolApi.getLesson] items: '
          'type=${items.runtimeType} len=${items is List ? items.length : "n/a"}');
      debugPrint('[SchoolApi.getLesson] title=${m['title']} '
          'title_en=${m['title_en']} title_ar=${m['title_ar']}');
      debugPrint('[SchoolApi.getLesson] not_published=${m['not_published']} '
          'status=${m['status']}');
    } else {
      debugPrint('[SchoolApi.getLesson] !! response is not a Map: '
          '${data.runtimeType}');
    }
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> logAttempt(Map<String, dynamic> body) async {
    final r = await api.post('/school/attempts', data: body);
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> saveBlockAnswer(
    String lessonId,
    String blockId, {
    required bool isCorrect,
    required Map<String, dynamic> answerJson,
  }) async {
    final r = await api.post(
      '/school/lessons/$lessonId/blocks/$blockId/answer',
      data: {'is_correct': isCorrect, 'answer_json': answerJson},
    );
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<Map<String, dynamic>>> getBlockAnswers(String lessonId) async {
    try {
      final r = await api.get('/school/lessons/$lessonId/block-answers');
      if (r.data is List) {
        return List<Map<String, dynamic>>.from(r.data as List);
      }
    } catch (_) {}
    return const [];
  }

  Future<Map<String, dynamic>> finishLesson(String lessonId) async {
    final r = await api.post('/school/lessons/$lessonId/finish');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<Map<String, dynamic>>> listAssessments(
      String gradeId, String lang) async {
    final r = await api.get('/school/assessments?grade_id=$gradeId&lang=$lang');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<Map<String, dynamic>> startAssessment(String assessmentId) async {
    final r = await api.post('/school/assessments/$assessmentId/start');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> getAttempt(String attemptId, String lang) async {
    final r =
        await api.get('/school/assessment-attempts/$attemptId?lang=$lang');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<Map<String, dynamic>>> myAssessmentHistory(
      {int limit = 20}) async {
    final r = await api.get('/school/me/assessment-history?limit=$limit');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<Map<String, dynamic>> skillDetail(String skillId, String lang) async {
    final r = await api.get('/school/skills/$skillId/detail?lang=$lang');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> submitAttempt(
      String attemptId, List<Map<String, dynamic>> answers) async {
    final r = await api.post('/school/assessment-attempts/$attemptId/submit',
        data: {'answers': answers});
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<Map<String, dynamic>>> myMastery(String lang) async {
    final r = await api.get('/school/me/mastery?lang=$lang');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<Map<String, dynamic>?> myCurriculum() async {
    final r = await api.get('/school/me/curriculum');
    if (r.data == null) return null;
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> enroll(String gradeId,
      {String? branchId}) async {
    final r = await api.post('/school/me/enroll', data: {
      'grade_id': gradeId,
      if (branchId != null) 'branch_id': branchId,
    });
    return Map<String, dynamic>.from(r.data as Map);
  }

  // ── Spaced repetition ──
  Future<List<Map<String, dynamic>>> reviewDue(String lang) async {
    final r = await api.get('/school/review/due?lang=$lang');
    return List<Map<String, dynamic>>.from(r.data as List);
  }

  Future<int> reviewCount() async {
    final r = await api.get('/school/review/count');
    return (r.data as Map)['due'] as int? ?? 0;
  }

  Future<List<Map<String, dynamic>>> nextItems(String skillId, String lang,
      {int limit = 10}) async {
    final r = await api
        .get('/school/review/next-items/$skillId?lang=$lang&limit=$limit');
    return List<Map<String, dynamic>>.from(r.data as List);
  }
}
