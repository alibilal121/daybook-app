import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/api/api_client.dart';
import '../../../core/network/connectivity_service.dart';
import '../services/school_api.dart';
import '../services/school_repository.dart';
import '../models/school_models.dart';

class SchoolProvider extends ChangeNotifier {
  SchoolProvider(this.api, ConnectivityService connectivity)
      : _api = SchoolApi(api),
        _repo = SchoolRepository(SchoolApi(api), connectivity);

  final ApiClient api;
  final SchoolApi _api;
  final SchoolRepository _repo;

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
        _subjects = await _repo.listSubjects(gradeId, lang);
        try {
          _reviewDue = await _api.reviewCount();
        } catch (_) {
          _reviewDue = 0;
        }
        _grades = [];
      } else {
        _grades = await _repo.listGrades(lang);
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
    return _repo.subjectTree(gradeId, subjectId, lang);
  }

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
