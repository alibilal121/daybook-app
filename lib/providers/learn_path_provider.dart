import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../models/learn_path.dart';

/// Learning path provider.
///
/// Sources courses from `/learning/courses`, then probes each course for
/// units. If a course has zero units it is skipped when auto-picking.
/// The user's explicit course choice is persisted to SharedPreferences so
/// it survives app restarts.
///
/// Flutter-web note: JSON-decoded maps have runtime types like
/// `JsLinkedHashMap<dynamic, dynamic>` that FAIL `Map<String, dynamic>.from()`,
/// so we build maps by hand in `_asStringMap` — works on web + mobile + desktop.
class LearnPathProvider extends ChangeNotifier {
  LearnPathProvider(this.api);
  final ApiClient api;

  static const _prefsKey = 'active_course_id';

  LearnPath _path = LearnPath.empty;
  List<Map<String, dynamic>> _enrolled = [];
  bool _loading = false;
  String? _activeCourseId;
  bool _prefsRestored = false;

  LearnPath get path => _path;
  List<Map<String, dynamic>> get enrolled => _enrolled;
  bool get loading => _loading;
  bool get hasActiveCourse => _path.active != null;
  bool get hasAnyEnrollment => _enrolled.isNotEmpty;

  // ─────────────────────────────────────────────────────────────────────
  // Public entry point
  // ─────────────────────────────────────────────────────────────────────
  Future<void> loadAll() async {
    _loading = true;
    notifyListeners();
    try {
      await _restoreActiveCourse();
      await loadEnrolled();
      await loadPath();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // Prefs
  // ─────────────────────────────────────────────────────────────────────
  Future<void> _restoreActiveCourse() async {
    if (_prefsRestored) return;
    _prefsRestored = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && saved.isNotEmpty) {
        _activeCourseId = saved;
        debugPrint('LearnPath: restored activeCourseId=$saved');
      }
    } catch (e) {
      debugPrint('LearnPath restore prefs: $e');
    }
  }

  Future<void> _persistActiveCourse(String id) async {
    if (id.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, id);
    } catch (_) {}
  }

  // ─────────────────────────────────────────────────────────────────────
  // Enrolled courses list
  // ─────────────────────────────────────────────────────────────────────
  Future<void> loadEnrolled() async {
    try {
      final res = await api.get('/learning/courses');
      _enrolled = _extractCourses(res.data);
      debugPrint('loadEnrolled: got ${_enrolled.length} courses');
      notifyListeners();
    } catch (e, st) {
      debugPrint('loadEnrolled: $e\n$st');
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // Units probe — lightweight (no lesson fetches)
  // ─────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> _probeUnits(String courseId) async {
    if (courseId.isEmpty) return const [];
    try {
      final r = await api.get('/learning/courses/$courseId/units');
      final raw = _extractList(r.data, ['units', 'data']);
      final out = <Map<String, dynamic>>[];
      for (final u in raw) {
        final m = _asStringMap(u);
        if (m != null) out.add(m);
      }
      return out;
    } catch (e) {
      debugPrint('probeUnits($courseId): $e');
      return const [];
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // Parallel lesson fetch + attach to unit maps
  // ─────────────────────────────────────────────────────────────────────
  Future<List<PathUnit>> _attachLessons(
      List<Map<String, dynamic>> unitMaps) async {
    if (unitMaps.isEmpty) return const [];
    final lessonResults = await Future.wait(
      unitMaps.map((m) async {
        final uid = _str(m['id']);
        if (uid.isEmpty) return <dynamic>[];
        try {
          final lr = await api.get('/learning/units/$uid/lessons');
          return _extractList(lr.data, ['lessons', 'data']);
        } catch (e) {
          debugPrint('lessons for $uid: $e');
          return <dynamic>[];
        }
      }),
    );
    final units = <PathUnit>[];
    for (var i = 0; i < unitMaps.length; i++) {
      unitMaps[i]['lessons'] = lessonResults[i];
      units.add(PathUnit.fromJson(unitMaps[i]));
    }
    debugPrint('loadPath: attached lessons — '
        '${units.map((u) => "${u.id}:${u.lessons.length}").join(", ")}');
    return units;
  }

  // ─────────────────────────────────────────────────────────────────────
  // Main path loader
  // ─────────────────────────────────────────────────────────────────────
  Future<void> loadPath() async {
    try {
      final res = await api.get('/learning/courses');
      final courses = _extractCourses(res.data);

      if (courses.isEmpty) {
        _path = LearnPath.empty;
        notifyListeners();
        return;
      }

      Map<String, dynamic> chosen = courses.first;
      List<Map<String, dynamic>> chosenUnitsRaw = [];

      if (_activeCourseId != null) {
        // Explicit pick — respect it even if it has zero units.
        for (final c in courses) {
          if (_str(c['id'] ?? c['course_id']) == _activeCourseId) {
            chosen = c;
            break;
          }
        }
        final cid = _str(chosen['id'] ?? chosen['course_id'] ?? '');
        chosenUnitsRaw = await _probeUnits(cid);
        debugPrint('loadPath: explicit pick $cid '
            '(units=${chosenUnitsRaw.length})');
      } else {
        // Auto-pick: walk courses, take first that has ≥1 unit.
        for (final c in courses) {
          final cid = _str(c['id'] ?? c['course_id'] ?? '');
          if (cid.isEmpty) continue;
          final probe = await _probeUnits(cid);
          if (probe.isNotEmpty) {
            chosen = c;
            chosenUnitsRaw = probe;
            _activeCourseId = cid;
            await _persistActiveCourse(cid);
            debugPrint('loadPath: auto-picked $cid '
                '(has ${probe.length} units)');
            break;
          }
          debugPrint('loadPath: skipped $cid (no units)');
        }
      }

      final chosenId = _str(chosen['id'] ?? chosen['course_id'] ?? '');
      debugPrint('loadPath: using courseId=$chosenId '
          'name=${chosen['name'] ?? chosen['title']}');

      final units = await _attachLessons(chosenUnitsRaw);

      _path = LearnPath(
        active: ActiveCourse(
          id: chosenId,
          language: _str(chosen['language']),
          name: _str(chosen['name'] ?? chosen['title'] ?? 'Course'),
          description: _str(chosen['description']),
          icon: _str(chosen['icon'] ?? '📘'),
          level: _str(chosen['level'] ?? 'Beginner'),
        ),
        units: units,
        progress: await _fetchProgress(),
        activeLessonId: null,
      );
      notifyListeners();
    } catch (e, st) {
      debugPrint('loadPath: $e\n$st');
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // Enrollment / activation — persist + reload
  // ─────────────────────────────────────────────────────────────────────
  Future<bool> enroll(String courseId) async {
    _activeCourseId = courseId;
    await _persistActiveCourse(courseId);
    debugPrint('enroll: persisted courseId=$courseId');
    await loadAll();
    return true;
  }

  Future<bool> activate(String courseId) async {
    _activeCourseId = courseId;
    await _persistActiveCourse(courseId);
    await loadAll();
    return true;
  }

  Future<bool> unenroll(String courseId) async {
    await loadAll();
    return true;
  }

  // ─────────────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────────────
  Future<PathProgress> _fetchProgress() async {
    try {
      final r = await api.get('/learning/progress');
      final m = _asStringMap(r.data);
      if (m == null) return PathProgress.empty;

      List<String> asStrList(dynamic v) {
        if (v is List) return v.map((e) => e.toString()).toList();
        if (v is String && v.startsWith('[')) {
          final cleaned =
              v.replaceAll('[', '').replaceAll(']', '').replaceAll('"', '');
          if (cleaned.trim().isEmpty) return const [];
          return cleaned.split(',').map((e) => e.trim()).toList();
        }
        return const [];
      }

      final prog = PathProgress(
        completedLessons: asStrList(m['completed_lessons']),
        completedUnits: asStrList(m['completed_units']),
        totalXp: (m['total_xp'] as num?)?.toInt() ?? 0,
        streak: (m['streak'] as num?)?.toInt() ?? 0,
        hearts: (m['hearts'] as num?)?.toInt() ?? 5,
      );
      debugPrint('loadPath progress: xp=${prog.totalXp} '
          'streak=${prog.streak} hearts=${prog.hearts} '
          'done=${prog.completedLessons.length}');
      return prog;
    } catch (e) {
      debugPrint('loadPath progress: $e');
      return PathProgress.empty;
    }
  }

  List<Map<String, dynamic>> _extractCourses(dynamic data) {
    final list = _extractList(data, ['courses', 'enrolled', 'data']);
    final out = <Map<String, dynamic>>[];
    for (final item in list) {
      final m = _asStringMap(item);
      if (m != null) out.add(m);
    }
    if (out.isEmpty) {
      debugPrint('learn/courses: raw response was: $data');
    }
    return out;
  }

  List<dynamic> _extractList(dynamic data, List<String> keys) {
    if (data is List) return data;
    if (data is Map) {
      for (final k in keys) {
        final v = data[k];
        if (v is List) return v;
      }
    }
    return const [];
  }

  Map<String, dynamic>? _asStringMap(dynamic v) {
    if (v == null) return null;
    if (v is Map<String, dynamic>) return v;
    if (v is Map) {
      final m = <String, dynamic>{};
      v.forEach((k, val) => m[k.toString()] = val);
      return m;
    }
    return null;
  }

  String _str(dynamic v) => v == null ? '' : v.toString();
}
