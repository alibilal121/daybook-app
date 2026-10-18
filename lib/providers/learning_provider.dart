import 'dart:async';
import 'dart:convert';
import '../core/cache/account_snapshot_cache.dart';
import '../core/network/offline_read.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import '../core/auth/session_token_store.dart';
import '../core/cache/lesson_cache.dart';
import '../core/db/offline_local_db.dart';
import '../core/network/connectivity_service.dart';
import '../models/achievement.dart';
import '../models/course.dart';
import '../models/daily_goal.dart';
import '../models/exercise.dart';
import '../models/leaderboard.dart';
import '../models/lesson.dart';
import '../models/progress.dart';
import '../models/unit.dart';
import '../screens/learning/services/offline_answer_grader.dart';
import '../screens/learning/services/learning_repository.dart';
import '../screens/learning/services/learning_sync_runner.dart';

class LearningProvider extends ChangeNotifier {
  LearningProvider(this.api, ConnectivityService connectivity)
      : _repo = LearningRepository(api, connectivity),
        _connectivity = connectivity {
    LearningSyncRunner.instance.init(api: api, connectivity: connectivity);
    // Fire-and-forget: drain anything left queued from a previous offline
    // session immediately, don't wait for a fresh online transition.
    LearningSyncRunner.instance.syncPending();
  }
  final ApiClient api;
  final LearningRepository _repo;
  final ConnectivityService _connectivity;

  Future<OfflineLocalDb> get _db => LearningOfflineDb.instance();

  bool _isPermanentApiError(Object error) {
    if (error is! ApiException) return false;
    final status = error.statusCode;
    return status != null && status >= 400 && status < 500 && status != 401;
  }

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
      if (prefs.getString('learning_course_id') == 'school') {
        final oldLanguage = prefs.getString('learning_lang');
        if (oldLanguage != null &&
            prefs.getString('learning_course_for_$oldLanguage') == 'school') {
          await prefs.remove('learning_course_for_$oldLanguage');
        }
        await prefs.remove('learning_course_id');
        await prefs.remove('learning_lang');
      }
      _learningLang = prefs.getString('learning_lang');
      _learningCourseId = prefs.getString('learning_course_id');
      if (_learningLang != null) {
        _learningCourseId =
            prefs.getString('learning_course_for_$_learningLang') ??
                _learningCourseId;
      }
      // Paint the saved choice immediately, even without any connection.
      notifyListeners();
      // Reconcile without delaying first paint or entering a downloaded course.
      if (_connectivity.isOnline) unawaited(_reconcilePersistedChoice(prefs));
    } catch (e) {
      debugPrint('hydratePersistedChoice error: $e');
    }
  }

  Future<void> _reconcilePersistedChoice(SharedPreferences prefs) async {
    final originalId = _learningCourseId;
    final token = SessionTokenStore.instance.token;
    try {
      final data = await savedCourseEnrollments();
      if (token != SessionTokenStore.instance.token ||
          originalId != _learningCourseId) {
        return;
      }
      // No active server enrollment must not erase a locally selected
      // language/course. The enrollment may not have synced yet.
      if (data['active'] is Map) {
        final active = data['active'] as Map;
        final course = active['course_id']?.toString();
        final language = active['language']?.toString();
        if (course != null &&
            course != 'school' &&
            course.isNotEmpty &&
            language != null &&
            language.isNotEmpty) {
          _learningLang = language;
          _learningCourseId = course;
          await prefs.setString('learning_lang', language);
          await prefs.setString('learning_course_id', course);
          await prefs.setString('learning_course_for_$language', course);
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Enrollment reconciliation skipped: $e');
    }
  }

  Future<Map<String, dynamic>> savedCourseEnrollments() async {
    final token = SessionTokenStore.instance.token;
    const key = 'learning:enrollments';
    return readWithOfflineFallback<Map<String, dynamic>>(
      preferCache: !_connectivity.isOnline,
      readCached: () async {
        final saved = await AccountSnapshotCache.read(key);
        if (saved is Map) return Map<String, dynamic>.from(saved);
        if (_connectivity.isOnline) return null;
        final prefs = await SharedPreferences.getInstance();
        final courses = await _repo.getCourses();
        return {
          'enrolled': courses
              .where((c) =>
                  prefs.getString('learning_course_for_${c.language}') ==
                      c.id ||
                  c.id == _learningCourseId)
              .map((c) => {
                    'course_id': c.id,
                    'language': c.language,
                    'name': c.name,
                    'course_name': c.name,
                    'icon': c.icon,
                    'level': c.level,
                  })
              .toList()
        };
      },
      fetchLive: () async {
        final response = await api.get('/enrollment/enrolled');
        final data = Map<String, dynamic>.from(response.data as Map);
        await AccountSnapshotCache.write(key, data, expectedToken: token);
        return data;
      },
    );
  }

  Future<Map<String, dynamic>> loadCourse(String courseId) =>
      _repo.getCourse(courseId);

  /// Called from the course screen after a successful load.
  Future<void> setLearningCourseId(String? id) async {
    if (id == 'school') return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (id == null || id.isEmpty) {
        await prefs.remove('learning_course_id');
        _learningCourseId = null;
      } else {
        await prefs.setString('learning_course_id', id);
        if (_learningLang != null) {
          await prefs.setString('learning_course_for_$_learningLang', id);
        }
        _learningCourseId = id;
        // Remember the choice on the server too, so every endpoint (and the
        // web app) resolves the same learning course.
        try {
          if (_connectivity.isOnline) {
            unawaited(api.post('/enrollment/enroll',
                data: {'courseId': id}).then<void>((_) {}, onError: (Object e) {
              debugPrint('enroll sync skipped: $e');
            }));
          }
        } catch (e) {
          debugPrint('enroll sync skipped: $e');
        }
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
      // Migrate the previously active course into its own language slot before
      // switching, including installations created before per-language saves.
      if (_learningLang != null &&
          _learningCourseId != null &&
          _learningCourseId!.isNotEmpty) {
        await prefs.setString(
            'learning_course_for_$_learningLang', _learningCourseId!);
      }
      if (code == null || code.isEmpty) {
        await prefs.remove('learning_lang');
        await prefs.remove('learning_course_id');
        _learningLang = null;
        _learningCourseId = null;
      } else {
        await prefs.setString('learning_lang', code);
        final savedCourse = prefs.getString('learning_course_for_$code');
        if (savedCourse == null) {
          await prefs.remove('learning_course_id');
        } else {
          await prefs.setString('learning_course_id', savedCourse);
        }
        _learningLang = code;
        _learningCourseId = savedCourse;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('setLearningLang error: $e');
    }
  }

  // Getters
  List<Course> get courses => _courses
      .where((course) => course.isLanguageCourse)
      .toList(growable: false);
  LearningProgress? get progress => _progress;
  DailyGoal? get dailyGoal => _dailyGoal;
  List<Achievement> get achievements => _achievements;
  Leaderboard? get leaderboard => _leaderboard;
  bool get loadingCourses => _loadingCourses;
  bool get loadingProgress => _loadingProgress;

  List<Unit> unitsFor(String courseId) => _unitsByCourse[courseId] ?? [];
  List<Lesson> lessonsFor(String unitId) => _lessonsByUnit[unitId] ?? [];

  /// The next lesson in the same unit, already loaded by the course path.
  /// Never return the lesson that the learner has just completed.
  Lesson? nextLessonAfter(String lessonId) {
    for (final lessons in _lessonsByUnit.values) {
      final index = lessons.indexWhere((lesson) => lesson.id == lessonId);
      if (index >= 0) {
        for (var i = index + 1; i < lessons.length; i++) {
          if (!isLessonCompleted(lessons[i].id)) return lessons[i];
        }
        return null;
      }
    }
    return null;
  }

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
  /// True when the last [loadExercises] was refused because the free plan's
  /// lesson for today is used up (API code DAILY_LESSON_LIMIT).
  bool dailyLimitHit = false;

  Future<List<Exercise>> loadExercises(String lessonId,
      {bool force = false}) async {
    dailyLimitHit = false;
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
      if (e is ApiException && e.code == 'DAILY_LESSON_LIMIT') {
        // Do not fall back to the offline cache: that would skip the daily limit.
        dailyLimitHit = true;
        notifyListeners();
        return [];
      }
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
  /// [correctAnswer] — the exercise's shipped correct answer (the caller
  /// already has it from the `Exercise` it's holding) — is only used when
  /// offline: the server is the real grader, but a lesson downloaded for
  /// offline use has to be gradeable with zero network, so a failed/queued
  /// submission is graded locally (normalized string match) for instant
  /// feedback, then replayed for real once back online.
  Future<Map<String, dynamic>?> submitAnswer(String exerciseId, String answer,
      {String? correctAnswer,
      String type = 'multiple-choice',
      Map<String, dynamic> metadata = const {}}) async {
    final originalToken = SessionTokenStore.instance.token;
    var ambiguousOutcome = false;
    if (_connectivity.isOnline) {
      try {
        final res =
            await api.post('/learning/exercises/$exerciseId/submit', data: {
          'answer': answer,
        });
        return res.data as Map<String, dynamic>;
      } catch (e) {
        if (_isPermanentApiError(e)) {
          debugPrint('submitAnswer error: $e');
          return null;
        }
        // The server may have accepted this submission before a timeout.
        ambiguousOutcome = true;
      }
    }
    final db = await _db;
    final ownerId = await _currentLearningUserId();
    if (ownerId == null) return null;
    await db.enqueueWrite(
      feature: 'learning',
      opType: 'submit_answer',
      ambiguousOutcome: ambiguousOutcome,
      expectedSessionToken: originalToken,
      payload: {
        'user_id': ownerId,
        'exercise_id': exerciseId,
        'answer': answer
      },
    );
    final localCorrect = correctAnswer != null &&
        gradeOfflineAnswer(
            answer: answer,
            correctAnswer: correctAnswer,
            type: type,
            metadata: metadata);
    return {
      'correct': localCorrect,
      'offline_pending': true,
    };
  }

  /// Keeps unfinished attempts on the server when online and queues them
  /// under the current account when offline. The UI also stores a local
  /// snapshot so resume is instant without waiting for the next sync.
  Future<void> saveLessonAttempt(String lessonId, int index, int correctCount,
      {bool completed = false}) async {
    final originalToken = SessionTokenStore.instance.token;
    final payload = {
      'current_exercise': index,
      'correct_count': correctCount,
      'xp_earned': 0,
      'completed': completed,
    };
    var ambiguousOutcome = false;
    if (_connectivity.isOnline) {
      try {
        await api.post('/learning/progress/attempt/$lessonId', data: payload);
        return;
      } catch (error) {
        if (_isPermanentApiError(error)) {
          debugPrint('Attempt save rejected: $error');
          return;
        }
        ambiguousOutcome = true;
      }
    }
    final ownerId = await _currentLearningUserId();
    if (ownerId == null) return;
    final db = await _db;
    await db.enqueueWrite(
        feature: 'learning',
        opType: 'save_attempt:$lessonId',
        coalesce: true,
        ambiguousOutcome: ambiguousOutcome,
        expectedSessionToken: originalToken,
        payload: {'user_id': ownerId, 'lesson_id': lessonId, ...payload});
  }

  // ── Complete lesson ─────────────────────────
  Future<Map<String, dynamic>?> completeLesson(String lessonId) async {
    final originalToken = SessionTokenStore.instance.token;
    var ambiguousOutcome = false;
    if (_connectivity.isOnline) {
      try {
        final res =
            await api.post('/learning/progress/lesson/$lessonId', data: {});
        await loadProgress(force: true);
        await loadDailyGoal();
        return res.data as Map<String, dynamic>;
      } catch (e) {
        if (_isPermanentApiError(e)) {
          debugPrint('completeLesson error: $e');
          return null;
        }
        ambiguousOutcome = true;
      }
    }
    final db = await _db;
    final ownerId = await _currentLearningUserId();
    if (ownerId == null) return null;
    await db.enqueueWrite(
      feature: 'learning',
      ambiguousOutcome: ambiguousOutcome,
      expectedSessionToken: originalToken,
      opType: 'complete_lesson',
      payload: {'user_id': ownerId, 'lesson_id': lessonId},
    );
    // Immediately unlock the next locally downloaded lesson. This state is
    // provisional and reconciles with the authoritative server on reconnect.
    if (_progress != null && !_progress!.completedLessons.contains(lessonId)) {
      final p = _progress!;
      _progress = LearningProgress(
        userId: p.userId,
        courseId: p.courseId,
        completedLessons: [...p.completedLessons, lessonId],
        completedUnits: p.completedUnits,
        currentUnitId: p.currentUnitId,
        currentLessonId: p.currentLessonId,
        totalXp: p.totalXp,
        streak: p.streak,
        longestStreak: p.longestStreak,
        hearts: p.hearts,
      );
      notifyListeners();
    }
    return {'offline_pending': true};
  }

  Future<int?> _currentLearningUserId() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final user = jsonDecode(prefs.getString('user') ?? '') as Map;
      final id = user['id'];
      return id is int && id > 0 ? id : null;
    } catch (_) {
      return null;
    }
  }

  /// Cache progress only under the authenticated account, never a global
  /// device key (multiple accounts can use the same phone).
  Future<String?> _progressCacheKey() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final user = jsonDecode(prefs.getString('user') ?? '') as Map;
      final id = user['id'];
      return id is int && id > 0 ? 'learning_progress_v1:$id' : null;
    } catch (_) {
      return null;
    }
  }

  /// Locally queued lesson completions remain visibly completed across an
  /// offline restart, without pretending that server XP was awarded already.
  Future<void> _mergePendingCompletions() async {
    if (_progress == null) return;
    final currentUser = await _currentLearningUserId();
    if (currentUser == null) return;
    final db = await _db;
    final pending = await db.getPendingWrites(
        feature: 'learning', ownerUserId: currentUser);
    final ids = <String>{..._progress!.completedLessons};
    for (final row in pending) {
      // A server-rejected completion cannot count as confirmed progress.
      if (row['status'] == 'failed') continue;
      if (row['op_type'] != 'complete_lesson') continue;
      try {
        final payload = jsonDecode(row['payload_json'] as String) as Map;
        if (payload['user_id'] != currentUser) continue;
        final lessonId = payload['lesson_id']?.toString();
        if (lessonId != null && lessonId.isNotEmpty) ids.add(lessonId);
      } catch (_) {}
    }
    if (ids.length != _progress!.completedLessons.length) {
      _progress = LearningProgress(
        userId: _progress!.userId,
        courseId: _progress!.courseId,
        completedLessons: ids.toList(),
        completedUnits: _progress!.completedUnits,
        currentUnitId: _progress!.currentUnitId,
        currentLessonId: _progress!.currentLessonId,
        totalXp: _progress!.totalXp,
        streak: _progress!.streak,
        longestStreak: _progress!.longestStreak,
        hearts: _progress!.hearts,
        heartsMax: _progress!.heartsMax,
      );
    }
  }

  // ── Progress ────────────────────────────────
  Future<void> loadProgress({bool force = false}) async {
    if (_progress != null && !force) return;
    _loadingProgress = true;
    notifyListeners();
    final key = await _progressCacheKey();
    try {
      if (!_connectivity.isOnline) throw ApiException('Offline');
      final res = await api
          .get('/learning/progress')
          .timeout(const Duration(seconds: 8));
      final data = Map<String, dynamic>.from(res.data as Map);
      _progress = LearningProgress.fromJson(data);
      if (key != null && _progress!.userId > 0) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(key, jsonEncode(data));
      }
    } catch (e) {
      debugPrint('loadProgress offline: $e');
      if (key != null) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final raw = prefs.getString(key);
          if (raw != null) {
            _progress = LearningProgress.fromJson(
                Map<String, dynamic>.from(jsonDecode(raw) as Map));
          }
        } catch (cacheError) {
          debugPrint('Cached progress unavailable: $cacheError');
        }
      }
    } finally {
      try {
        await _mergePendingCompletions();
      } catch (e) {
        debugPrint('Pending progress overlay failed: $e');
      }
      _loadingProgress = false;
      notifyListeners();
    }
  }

  // ── Daily Goal ──────────────────────────────
  Future<void> loadDailyGoal() async {
    if (!_connectivity.isOnline) return;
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
    _learningLang = null;
    _learningCourseId = null;
    _currentCourseFlag = null;
    _currentCourseTitle = null;
    _loadingCourses = false;
    _loadingProgress = false;
    dailyLimitHit = false;
    notifyListeners();
  }
}
