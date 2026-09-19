/// Data returned from /learning/learn-path
class LearnPath {
  LearnPath({
    this.active,
    required this.units,
    required this.progress,
    this.activeLessonId,
  });

  factory LearnPath.fromJson(Map<String, dynamic> j) {
    return LearnPath(
      active: j['active'] != null ? ActiveCourse.fromJson(j['active']) : null,
      units:
          (j['units'] as List? ?? []).map((u) => PathUnit.fromJson(u)).toList(),
      progress: PathProgress.fromJson(j['progress'] ?? {}),
      activeLessonId: j['activeLessonId'] as String?,
    );
  }
  final ActiveCourse? active;
  final List<PathUnit> units;
  final PathProgress progress;
  final String? activeLessonId;

  static final empty = LearnPath(
    units: [],
    progress: PathProgress.empty,
  );
}

class ActiveCourse {
  ActiveCourse({
    required this.id,
    required this.language,
    required this.name,
    required this.description,
    required this.icon,
    required this.level,
  });

  factory ActiveCourse.fromJson(Map<String, dynamic> j) => ActiveCourse(
        id: j['course_id'] ?? '',
        language: j['language'] ?? '',
        name: j['name'] ?? '',
        description: j['description'] ?? '',
        icon: j['icon'] ?? '📘',
        level: j['level'] ?? 'Beginner',
      );
  final String id;
  final String language;
  final String name;
  final String description;
  final String icon;
  final String level;
}

class PathUnit {
  PathUnit({
    required this.id,
    required this.title,
    required this.description,
    required this.orderNumber,
    required this.vocabCount,
    required this.lessons,
  });

  factory PathUnit.fromJson(Map<String, dynamic> j) => PathUnit(
        id: j['id'] ?? '',
        title: j['title'] ?? '',
        description: j['description'] ?? '',
        orderNumber: (j['order_number'] as num?)?.toInt() ?? 0,
        vocabCount: (j['vocab_count'] as num?)?.toInt() ?? 0,
        lessons: (j['lessons'] as List? ?? [])
            .map((l) => PathLesson.fromJson(l))
            .toList(),
      );
  final String id;
  final String title;
  final String description;
  final int orderNumber;
  final int vocabCount;
  final List<PathLesson> lessons;
}

class PathLesson {
  PathLesson({
    required this.id,
    required this.title,
    required this.type,
    required this.xpReward,
    required this.estimatedTime,
    required this.orderNumber,
    required this.completed,
    required this.unlocked,
  });

  factory PathLesson.fromJson(Map<String, dynamic> j) => PathLesson(
        id: j['id'] ?? '',
        title: j['title'] ?? '',
        type: j['type'] ?? 'regular',
        xpReward: (j['xp_reward'] as num?)?.toInt() ?? 10,
        estimatedTime: (j['estimated_time'] as num?)?.toInt() ?? 5,
        orderNumber: (j['order_number'] as num?)?.toInt() ?? 0,
        completed: j['completed'] == true,
        // Match React: only `unlocked === false` locks; missing means unlocked.
        unlocked: j['unlocked'] != false,
      );
  final String id;
  final String title;
  final String type;
  final int xpReward;
  final int estimatedTime;
  final int orderNumber;
  final bool completed;
  final bool unlocked;

  bool get isCheckpoint => type == 'checkpoint';
  bool get isStory => type == 'story';
}

class PathProgress {
  PathProgress({
    required this.completedLessons,
    required this.completedUnits,
    required this.totalXp,
    required this.streak,
    required this.hearts,
  });

  factory PathProgress.fromJson(Map<String, dynamic> j) => PathProgress(
        completedLessons: (j['completedLessons'] as List? ?? [])
            .map((e) => e.toString())
            .toList(),
        completedUnits: (j['completedUnits'] as List? ?? [])
            .map((e) => e.toString())
            .toList(),
        totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
        streak: (j['streak'] as num?)?.toInt() ?? 0,
        hearts: (j['hearts'] as num?)?.toInt() ?? 5,
      );
  final List<String> completedLessons;
  final List<String> completedUnits;
  final int totalXp;
  final int streak;
  final int hearts;

  static final empty = PathProgress(
    completedLessons: [],
    completedUnits: [],
    totalXp: 0,
    streak: 0,
    hearts: 5,
  );

  bool isLessonCompleted(String id) => completedLessons.contains(id);
  bool isUnitCompleted(String id) => completedUnits.contains(id);
}
