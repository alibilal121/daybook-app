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
      gems: (j['gems'] is num ? (j['gems'] as num).toInt() : int.tryParse(j['gems']?.toString() ?? '') ?? 0),
      streakFreezes: (j['streakFreezes'] is num ? (j['streakFreezes'] as num).toInt() : int.tryParse(j['streakFreezes']?.toString() ?? '') ?? 0),
      hearts: (j['hearts'] is num ? (j['hearts'] as num).toInt() : int.tryParse(j['hearts']?.toString() ?? '') ?? 5) ?? 5,
      // Backend sends `hearts_max` (snake_case, from game_settings).
      // Fall back to `maxHearts` for older endpoints, then a sane default.
      maxHearts: (j['hearts_max'] is num ? (j['hearts_max'] as num).toInt() : int.tryParse(j['hearts_max']?.toString() ?? '') ?? 5) ??
          (j['maxHearts'] is num ? (j['maxHearts'] as num).toInt() : int.tryParse(j['maxHearts']?.toString() ?? '') ?? 0) ??
          5,
      streak: (j['streak'] is num ? (j['streak'] as num).toInt() : int.tryParse(j['streak']?.toString() ?? '') ?? 0),
      longestStreak: (j['longestStreak'] is num ? (j['longestStreak'] as num).toInt() : int.tryParse(j['longestStreak']?.toString() ?? '') ?? 0),
      totalXp: (j['totalXp'] is num ? (j['totalXp'] as num).toInt() : int.tryParse(j['totalXp']?.toString() ?? '') ?? 0),
      level: (j['level'] is num ? (j['level'] as num).toInt() : int.tryParse(j['level']?.toString() ?? '') ?? 1) ?? 1,
      xpInLevel: (j['xpInLevel'] is num ? (j['xpInLevel'] as num).toInt() : int.tryParse(j['xpInLevel']?.toString() ?? '') ?? 0),
      xpForLevel: (j['xpForLevel'] is num ? (j['xpForLevel'] as num).toInt() : int.tryParse(j['xpForLevel']?.toString() ?? '') ?? 0) ?? 100,
      xpToNext: (j['xpToNext'] is num ? (j['xpToNext'] as num).toInt() : int.tryParse(j['xpToNext']?.toString() ?? '') ?? 0) ?? 100,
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
      targetValue: (j['targetValue'] is num ? (j['targetValue'] as num).toInt() : int.tryParse(j['targetValue']?.toString() ?? '') ?? 0) ?? 1,
      xpReward: (j['xpReward'] is num ? (j['xpReward'] as num).toInt() : int.tryParse(j['xpReward']?.toString() ?? '') ?? 0),
      currentValue: (j['currentValue'] is num ? (j['currentValue'] as num).toInt() : int.tryParse(j['currentValue']?.toString() ?? '') ?? 0),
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
