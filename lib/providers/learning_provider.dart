import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/cache/lesson_cache.dart';
import '../models/achievement.dart';
import '../models/course.dart';
import '../models/daily_goal.dart';
import '../models/exercise.dart';
import '../models/leaderboard.dart';
import '../models/lesson.dart';
import '../models/progress.dart';
import '../models/unit.dart';
import '../screens/learning/services/learning_repository.dart';

class LearningProvider extends ChangeNotifier {
  LearningProvider(this.api) : _repo = LearningRepository(api);
  final ApiClient api;
  final LearningRepository _repo;

  // Caches
  List<Course> _courses = [];
  final Map<String, List<Unit>> _unitsByCourse = {};
  final Map<String, List<Lesson>> _lessonsByUnit = {};
  final Map<String, List<Exercise>> _exercisesByLesson = {};
  LearningProgress? _progress;
  DailyGoal? _dailyGoal;
  List<Achievement> _achievements = [];
  Leaderboard? _leaderboard;

  // Loading flags
  bool _loadingCourses = false;
  bool _loadingProgress = false;

  // ── Persisted choice — mirrors React's LocaleContext localStorage keys
  //   learning_lang         — 'Chinese', 'Spanish', …
  //   learning_course_id    — id of the last-opened course
  String? _learningLang;
  String? _learningCourseId;

  String? get learningLang => _learningLang;
  String? get learningCourseId => _learningCourseId;
  bool get needsOnboarding => _learningLang == null;

  // ── Currently-open course header (flag + title) ──
  // Set by the embedded CourseDetailScreen once it loads, so the shell's
  // app bar (the '/learn' tab) can show them instead of a generic title.
  String? _currentCourseFlag;
  String? _currentCourseTitle;
  String? get currentCourseFlag => _currentCourseFlag;
  String? get currentCourseTitle => _currentCourseTitle;

  void setCurrentCourseMeta({String? flag, String? title}) {
    if (_currentCourseFlag == flag && _currentCourseTitle == title) return;
    _currentCourseFlag = flag;
    _currentCourseTitle = title;
    notifyListeners();
  }

  /// Reads the persisted choice once at app boot.
  Future<void> hydratePersistedChoice() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _learningLang = prefs.getString('learning_lang');
      _learningCourseId = prefs.getString('learning_course_id');
      notifyListeners();
    } catch (e) {
      debugPrint('hydratePersistedChoice error: $e');
    }
  }

  /// Called from the course screen after a successful load.
  Future<void> setLearningCourseId(String? id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (id == null || id.isEmpty) {
        await prefs.remove('learning_course_id');
        _learningCourseId = null;
      } else {
        await prefs.setString('learning_course_id', id);
        _learningCourseId = id;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('setLearningCourseId error: $e');
    }
  }

  /// Called from the language picker. Clears the cached course id —
  /// the next course that opens will set it.
  Future<void> setLearningLang(String? code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (code == null || code.isEmpty) {
        await prefs.remove('learning_lang');
        await prefs.remove('learning_course_id');
        _learningLang = null;
        _learningCourseId = null;
      } else {
        await prefs.setString('learning_lang', code);
        await prefs.remove('learning_course_id');
        _learningLang = code;
        _learningCourseId = null;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('setLearningLang error: $e');
    }
  }

  // Getters
  List<Course> get courses => _courses;
  LearningProgress? get progress => _progress;
  DailyGoal? get dailyGoal => _dailyGoal;
  List<Achievement> get achievements => _achievements;
  Leaderboard? get leaderboard => _leaderboard;
  bool get loadingCourses => _loadingCourses;
  bool get loadingProgress => _loadingProgress;

  List<Unit> unitsFor(String courseId) => _unitsByCourse[courseId] ?? [];
  List<Lesson> lessonsFor(String unitId) => _lessonsByUnit[unitId] ?? [];
  List<Exercise> exercisesFor(String lessonId) =>
      _exercisesByLesson[lessonId] ?? [];

  // ── Courses ─────────────────────────────────
  Future<void> loadCourses({bool force = false}) async {
    if (_courses.isNotEmpty && !force) return;
    _loadingCourses = true;
    notifyListeners();
    try {
      _courses = await _repo.getCourses();
    } catch (e) {
      debugPrint('loadCourses error: $e');
    } finally {
      _loadingCourses = false;
      notifyListeners();
    }
  }

  // ── Units ───────────────────────────────────
  Future<List<Unit>> loadUnits(String courseId, {bool force = false}) async {
    if (_unitsByCourse.containsKey(courseId) && !force) {
      return _unitsByCourse[courseId]!;
    }
    try {
      final list = await _repo.getUnits(courseId);
      _unitsByCourse[courseId] = list;
      notifyListeners();
      return list;
    } catch (e) {
      debugPrint('loadUnits error: $e');
      return [];
    }
  }

  // ── Lessons ─────────────────────────────────
  Future<List<Lesson>> loadLessons(String unitId, {bool force = false}) async {
    if (_lessonsByUnit.containsKey(unitId) && !force) {
      return _lessonsByUnit[unitId]!;
    }
    try {
      final list = await _repo.getLessons(unitId);
      _lessonsByUnit[unitId] = list;
      notifyListeners();
      return list;
    } catch (e) {
      debugPrint('loadLessons error: $e');
      return [];
    }
  }

  // ── Exercises ───────────────────────────────
  Future<List<Exercise>> loadExercises(String lessonId,
      {bool force = false}) async {
    if (_exercisesByLesson.containsKey(lessonId) && !force) {
      return _exercisesByLesson[lessonId]!;
    }
    // An explicit download (CourseDownloadManager) takes priority over a
    // live fetch — only when nothing was downloaded do we fall through to
    // the existing live-fetch + LessonCache fallback below, unchanged.
    try {
      final downloaded = await _repo.getDownloadedExercises(lessonId);
      if (downloaded != null && downloaded.isNotEmpty) {
        _exercisesByLesson[lessonId] = downloaded;
        notifyListeners();
        return downloaded;
      }
    } catch (e) {
      debugPrint('getDownloadedExercises error: $e');
    }
    try {
      final res = await api.get('/learning/lessons/$lessonId/exercises');
      final list = (res.data as List).map((j) => Exercise.fromJson(j)).toList();
      _exercisesByLesson[lessonId] = list;
      // Save to cache for offline use
      try {
        await LessonCache.saveLesson(lessonId, {'exercises': res.data});
      } catch (_) {}
      notifyListeners();
      return list;
    } catch (e) {
      debugPrint('loadExercises error: $e (trying cache)');
      // Fallback: read from local cache
      final cached = await LessonCache.getLesson(lessonId);
      if (cached != null && cached['exercises'] is List) {
        final list = (cached['exercises'] as List)
            .map((j) => Exercise.fromJson(j as Map<String, dynamic>))
            .toList();
        _exercisesByLesson[lessonId] = list;
        debugPrint('📦 Loaded ${list.length} exercises from cache');
        notifyListeners();
        return list;
      }
      return [];
    }
  }

  // ── Submit exercise answer ──────────────────
  Future<Map<String, dynamic>?> submitAnswer(
      String exerciseId, String answer) async {
    try {
      final res =
          await api.post('/learning/exercises/$exerciseId/submit', data: {
        'answer': answer,
      });
      return res.data as Map<String, dynamic>;
    } catch (e) {
      debugPrint('submitAnswer error: $e');
      return null;
    }
  }

  // ── Complete lesson ─────────────────────────
  Future<Map<String, dynamic>?> completeLesson(String lessonId) async {
    try {
      final res =
          await api.post('/learning/progress/lesson/$lessonId', data: {});
      await loadProgress(force: true);
      await loadDailyGoal();
      return res.data as Map<String, dynamic>;
    } catch (e) {
      debugPrint('completeLesson error: $e');
      return null;
    }
  }

  // ── Progress ────────────────────────────────
  Future<void> loadProgress({bool force = false}) async {
    if (_progress != null && !force) return;
    _loadingProgress = true;
    notifyListeners();
    try {
      final res = await api.get('/learning/gamification/summary');
      final data = res.data as Map<String, dynamic>;
      try {
        _progress = LearningProgress.fromJson(data);
      } catch (parseErr) {
        // Print the raw payload so we can pinpoint the missing field.
        debugPrint('loadProgress parse failed: $parseErr');
        debugPrint('loadProgress raw payload: $data');
        _progress = null;
      }
    } catch (e) {
      debugPrint('loadProgress error: $e');
    } finally {
      _loadingProgress = false;
      notifyListeners();
    }
  }

  // ── Daily Goal ──────────────────────────────
  Future<void> loadDailyGoal() async {
    try {
      final res = await api.get('/learning/gamification/summary');
      _dailyGoal = DailyGoal.fromJson(res.data as Map<String, dynamic>);
      notifyListeners();
    } catch (e) {
      debugPrint('loadDailyGoal error: $e');
    }
  }

  // ── Achievements ────────────────────────────
  Future<void> loadAchievements() async {
    try {
      final res = await api.get('/learning/achievements/user');
      _achievements = (res.data as List)
          .map((j) => Achievement.fromJson(j as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('loadAchievements error: $e');
    }
  }

  // ── Leaderboard ─────────────────────────────
  Future<void> loadLeaderboard() async {
    try {
      final res = await api.get('/learning/leaderboard');
      _leaderboard = Leaderboard.fromJson(res.data as Map<String, dynamic>);
      notifyListeners();
    } catch (e) {
      debugPrint('loadLeaderboard error: $e');
    }
  }

  // ── Utilities ───────────────────────────────
  bool isLessonCompleted(String lessonId) =>
      _progress?.completedLessons.contains(lessonId) ?? false;

  bool isUnitCompleted(String unitId) =>
      _progress?.completedUnits.contains(unitId) ?? false;

  void clear() {
    _courses.clear();
    _unitsByCourse.clear();
    _lessonsByUnit.clear();
    _exercisesByLesson.clear();
    _progress = null;
    _dailyGoal = null;
    _achievements = [];
    _leaderboard = null;
    notifyListeners();
  }
}
