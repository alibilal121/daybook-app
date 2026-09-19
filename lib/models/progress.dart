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
  });

  factory LearningProgress.fromJson(Map<String, dynamic> json) {
    return LearningProgress(
      userId: json['user_id'],
      courseId: json['course_id'],
      completedLessons: json['completed_lessons'] != null
          ? List<String>.from(json['completed_lessons'])
          : [],
      completedUnits: json['completed_units'] != null
          ? List<String>.from(json['completed_units'])
          : [],
      currentUnitId: json['current_unit_id'],
      currentLessonId: json['current_lesson_id'],
      totalXp: json['total_xp'] ?? 0,
      streak: json['streak'] ?? 0,
      longestStreak: json['longest_streak'] ?? 0,
      hearts: json['hearts'] ?? 5,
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
}
