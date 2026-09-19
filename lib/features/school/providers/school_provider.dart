import 'package:flutter/material.dart';
import '../../../core/api/api_client.dart';
import '../services/school_api.dart';
import '../models/school_models.dart';

class SchoolProvider extends ChangeNotifier {
  SchoolProvider(this.api) : _api = SchoolApi(api);

  final ApiClient api;
  final SchoolApi _api;

  // Curriculum
  Map<String, dynamic>? _curriculum;
  List<SchoolGrade> _grades = [];
  List<SchoolSubject> _subjects = [];
  bool _loading = false;
  String? _error;

  // Review count (badge)
  int _reviewDue = 0;

  Map<String, dynamic>? get curriculum => _curriculum;
  List<SchoolGrade> get grades => _grades;
  List<SchoolSubject> get subjects => _subjects;
  bool get loading => _loading;
  String? get error => _error;
  int get reviewDue => _reviewDue;
  bool get isEnrolled => _curriculum?['grade_id'] != null;

  // ─────────────────────────────────────────────────────
  Future<void> load({String lang = 'en'}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _curriculum = await _api.myCurriculum();
      if (isEnrolled) {
        final gradeId = _curriculum!['grade_id'] as String;
        final results = await Future.wait([
          _api.listSubjects(gradeId, lang),
          _api.reviewCount(),
        ]);
        _subjects = (results[0] as List<Map<String, dynamic>>).map(SchoolSubject.fromJson).toList();
        _reviewDue = results[1] as int;
        _grades = [];
      } else {
        final rows = await _api.listGrades(lang);
        _grades = rows.map(SchoolGrade.fromJson).toList();
        _subjects = [];
        _reviewDue = 0;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> enroll(String gradeId) async {
    await _api.enroll(gradeId);
    await load();
  }

  Future<List<SchoolTerm>> loadSubjectTree(String gradeId, String subjectId, String lang) async {
    final rows = await _api.subjectTree(gradeId, subjectId, lang);
    return rows.map(SchoolTerm.fromJson).toList();
  }

  Future<SchoolLessonDetail> loadLesson(String lessonId, String lang) async {
    final row = await _api.getLesson(lessonId, lang);
    return SchoolLessonDetail.fromJson(row);
  }

  Future<Map<String, dynamic>> finishLesson(String lessonId) => _api.finishLesson(lessonId);

  Future<void> saveBlockAnswer(
    String lessonId,
    String blockId, {
    required bool isCorrect,
    required Map<String, dynamic> answerJson,
  }) =>
      _api.saveBlockAnswer(
        lessonId,
        blockId,
        isCorrect: isCorrect,
        answerJson: answerJson,
      );

  Future<List<Map<String, dynamic>>> getBlockAnswers(String lessonId) =>
      _api.getBlockAnswers(lessonId);

  Future<List<Map<String, dynamic>>> listAssessments(String gradeId, String lang) => _api.listAssessments(gradeId, lang);
  Future<Map<String, dynamic>> startAssessment(String assessmentId) => _api.startAssessment(assessmentId);
  Future<Map<String, dynamic>> getAttempt(String attemptId, String lang) => _api.getAttempt(attemptId, lang);
  Future<Map<String, dynamic>> submitAttempt(String attemptId, List<Map<String, dynamic>> answers) => _api.submitAttempt(attemptId, answers);

  Future<List<Map<String, dynamic>>> myAssessmentHistory({int limit = 20}) =>
      _api.myAssessmentHistory(limit: limit);

  Future<Map<String, dynamic>> skillDetail(String skillId, String lang) =>
      _api.skillDetail(skillId, lang);

  Future<void> logAttempt(Map<String, dynamic> body) async {
    await _api.logAttempt(body);
  }

  Future<List<SchoolMastery>> loadMastery(String lang) async {
    final rows = await _api.myMastery(lang);
    return rows.map(SchoolMastery.fromJson).toList();
  }

  Future<List<SchoolReviewItem>> loadReviewDue(String lang) async {
    final rows = await _api.reviewDue(lang);
    return rows.map(SchoolReviewItem.fromJson).toList();
  }

  Future<List<SchoolItem>> loadNextItems(String skillId, String lang, {int limit = 10}) async {
    final rows = await _api.nextItems(skillId, lang, limit: limit);
    return rows.map(SchoolItem.fromJson).toList();
  }
}
