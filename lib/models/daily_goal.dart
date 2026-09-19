class DailyGoal {
  DailyGoal({
    this.targetXp = 50,
    this.targetLessons = 3,
    this.currentXp = 0,
    this.currentLessons = 0,
    this.isComplete = false,
  });

  factory DailyGoal.fromJson(Map<String, dynamic> json) {
    return DailyGoal(
      targetXp: json['targetXp'] as int? ?? 50,
      targetLessons: json['targetLessons'] as int? ?? 3,
      currentXp: json['currentXp'] as int? ?? 0,
      currentLessons: json['currentLessons'] as int? ?? 0,
      isComplete: json['isComplete'] as bool? ?? false,
    );
  }
  final int targetXp;
  final int targetLessons;
  final int currentXp;
  final int currentLessons;
  final bool isComplete;

  double get xpProgress => targetXp > 0 ? currentXp / targetXp : 0;
  double get lessonProgress =>
      targetLessons > 0 ? currentLessons / targetLessons : 0;

  Map<String, dynamic> toJson() => {
        'targetXp': targetXp,
        'targetLessons': targetLessons,
        'currentXp': currentXp,
        'currentLessons': currentLessons,
        'isComplete': isComplete,
      };
}
