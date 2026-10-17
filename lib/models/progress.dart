class LearningProgress {
  LearningProgress({
    required this.userId,
    this.courseId,
    this.completedLessons = const [],
    this.completedUnits = const [],
    this.currentUnitId,
    this.currentLessonId,
    this.totalXp = 0,
    this.streak = 0,
    this.longestStreak = 0,
    this.hearts = 5,
    this.heartsMax,
  });

  factory LearningProgress.fromJson(Map<String, dynamic> json) {
    // Tolerant to both /learning/progress (snake_case) and
    // /learning/gamification/summary (camelCase + missing fields).
    num? pickNum(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v is num) return v;
      }
      return null;
    }

    return LearningProgress(
      userId: pickNum(['user_id', 'userId'])?.toInt() ?? 0,
      courseId: (json['course_id'] ?? json['courseId']) as String?,
      completedLessons: json['completed_lessons'] != null
          ? List<String>.from(json['completed_lessons'])
          : const [],
      completedUnits: json['completed_units'] != null
          ? List<String>.from(json['completed_units'])
          : const [],
      currentUnitId:
          (json['current_unit_id'] ?? json['currentUnitId']) as String?,
      currentLessonId:
          (json['current_lesson_id'] ?? json['currentLessonId']) as String?,
      totalXp: pickNum(['total_xp', 'totalXp'])?.toInt() ?? 0,
      streak: pickNum(['streak'])?.toInt() ?? 0,
      longestStreak: pickNum(['longest_streak', 'longestStreak'])?.toInt() ?? 0,
      hearts: pickNum(['hearts'])?.toInt() ?? 5,
      heartsMax: pickNum(['hearts_max', 'maxHearts'])?.toInt(),
    );
  }
  final int userId;
  final String? courseId;
  final List<String> completedLessons;
  final List<String> completedUnits;
  final String? currentUnitId;
  final String? currentLessonId;
  final int totalXp;
  final int streak;
  final int longestStreak;
  final int hearts;
  // Null = server has not supplied a confirmed admin cap. Never assume 5.
  final int? heartsMax;
}
