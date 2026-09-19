class UserPrefs {
  final int dailyGoalMinutes;
  final bool onboardingComplete;
  final int gems;
  final int streakFreezes;

  UserPrefs({
    required this.dailyGoalMinutes,
    required this.onboardingComplete,
    required this.gems,
    required this.streakFreezes,
  });

  factory UserPrefs.fromJson(Map<String, dynamic> j) => UserPrefs(
        dailyGoalMinutes: (j['dailyGoalMinutes'] as num?)?.toInt() ?? 10,
        onboardingComplete: j['onboardingComplete'] == true,
        gems: (j['gems'] as num?)?.toInt() ?? 0,
        streakFreezes: (j['streakFreezes'] as num?)?.toInt() ?? 0,
      );

  static final empty = UserPrefs(
    dailyGoalMinutes: 10,
    onboardingComplete: false,
    gems: 0,
    streakFreezes: 0,
  );

  /// Maps minutes → target XP
  int get targetXp {
    switch (dailyGoalMinutes) {
      case 5:
        return 30;
      case 10:
        return 50;
      case 15:
        return 80;
      case 20:
        return 100;
      case 30:
        return 150;
      default:
        return 50;
    }
  }

  /// A friendly label
  String get goalLabel {
    if (dailyGoalMinutes <= 5) return 'Casual';
    if (dailyGoalMinutes <= 10) return 'Regular';
    if (dailyGoalMinutes <= 15) return 'Serious';
    if (dailyGoalMinutes <= 20) return 'Intense';
    return 'Insane';
  }
}
