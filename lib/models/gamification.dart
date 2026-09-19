/// User's gamification summary — hearts, gems, streak, level.
class GamificationSummary {
  GamificationSummary({
    required this.gems,
    required this.streakFreezes,
    required this.hearts,
    required this.maxHearts,
    required this.streak,
    required this.longestStreak,
    required this.totalXp,
    required this.level,
    required this.xpInLevel,
    required this.xpForLevel,
    required this.xpToNext,
  });

  factory GamificationSummary.fromJson(Map<String, dynamic> j) {
    return GamificationSummary(
      gems: (j['gems'] as num?)?.toInt() ?? 0,
      streakFreezes: (j['streakFreezes'] as num?)?.toInt() ?? 0,
      hearts: (j['hearts'] as num?)?.toInt() ?? 5,
      // Backend sends `hearts_max` (snake_case, from game_settings).
      // Fall back to `maxHearts` for older endpoints, then a sane default.
      maxHearts: (j['hearts_max'] as num?)?.toInt() ??
          (j['maxHearts'] as num?)?.toInt() ??
          5,
      streak: (j['streak'] as num?)?.toInt() ?? 0,
      longestStreak: (j['longestStreak'] as num?)?.toInt() ?? 0,
      totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
      level: (j['level'] as num?)?.toInt() ?? 1,
      xpInLevel: (j['xpInLevel'] as num?)?.toInt() ?? 0,
      xpForLevel: (j['xpForLevel'] as num?)?.toInt() ?? 100,
      xpToNext: (j['xpToNext'] as num?)?.toInt() ?? 100,
    );
  }
  final int gems;
  final int streakFreezes;
  final int hearts;
  final int maxHearts;
  final int streak;
  final int longestStreak;
  final int totalXp;
  final int level;
  final int xpInLevel;
  final int xpForLevel;
  final int xpToNext;

  double get levelProgress =>
      xpForLevel > 0 ? (xpInLevel / xpForLevel).clamp(0.0, 1.0) : 0.0;

  static final empty = GamificationSummary(
    gems: 0,
    streakFreezes: 0,
    hearts: 5,
    maxHearts: 5,
    streak: 0,
    longestStreak: 0,
    totalXp: 0,
    level: 1,
    xpInLevel: 0,
    xpForLevel: 100,
    xpToNext: 100,
  );
}

/// A daily quest with user's progress.
class Quest {
  Quest({
    required this.id,
    required this.title,
    this.description,
    required this.icon,
    required this.questType,
    required this.targetValue,
    required this.xpReward,
    required this.currentValue,
    required this.completed,
    required this.rewardClaimed,
  });

  factory Quest.fromJson(Map<String, dynamic> j) {
    return Quest(
      id: j['id'] as String,
      title: j['title'] as String,
      description: j['description'] as String?,
      icon: (j['icon'] as String?) ?? '🎯',
      questType: j['questType'] as String? ?? 'unknown',
      targetValue: (j['targetValue'] as num?)?.toInt() ?? 1,
      xpReward: (j['xpReward'] as num?)?.toInt() ?? 0,
      currentValue: (j['currentValue'] as num?)?.toInt() ?? 0,
      completed: j['completed'] == true,
      rewardClaimed: j['rewardClaimed'] == true,
    );
  }
  final String id;
  final String title;
  final String? description;
  final String icon;
  final String questType;
  final int targetValue;
  final int xpReward;
  final int currentValue;
  final bool completed;
  final bool rewardClaimed;

  double get progress =>
      targetValue > 0 ? (currentValue / targetValue).clamp(0.0, 1.0) : 0.0;
}
