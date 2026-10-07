class UserPrefs {
  final int dailyGoalMinutes;
  final bool onboardingComplete;
  final int gems;
  final int streakFreezes;

  /// 'student' | 'none' | null (not asked yet — School stays visible).
  final String? schoolMode;
  final int? weeklyWordGoal;

  UserPrefs({
    required this.dailyGoalMinutes,
    required this.onboardingComplete,
    required this.gems,
    required this.streakFreezes,
    this.schoolMode,
    this.weeklyWordGoal,
  });

  /// School is hidden only when the learner said they are not in school.
  bool get schoolHidden => schoolMode == 'none';

  UserPrefs copyWith({
    int? dailyGoalMinutes,
    bool? onboardingComplete,
    String? schoolMode,
    int? weeklyWordGoal,
  }) =>
      UserPrefs(
        dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
        onboardingComplete: onboardingComplete ?? this.onboardingComplete,
        gems: gems,
        streakFreezes: streakFreezes,
        schoolMode: schoolMode ?? this.schoolMode,
        weeklyWordGoal: weeklyWordGoal ?? this.weeklyWordGoal,
      );

  factory UserPrefs.fromJson(Map<String, dynamic> j) => UserPrefs(
        dailyGoalMinutes: (j['dailyGoalMinutes'] as num?)?.toInt() ?? 10,
        onboardingComplete: j['onboardingComplete'] == true,
        gems: (j['gems'] as num?)?.toInt() ?? 0,
        streakFreezes: (j['streakFreezes'] as num?)?.toInt() ?? 0,
        schoolMode: j['schoolMode']?.toString(),
        weeklyWordGoal: (j['weeklyWordGoal'] as num?)?.toInt(),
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
