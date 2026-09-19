class Achievement {
  Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.criteriaType,
    required this.criteriaValue,
    required this.xpReward,
    this.unlockedAt,
  });

  factory Achievement.fromJson(Map<String, dynamic> json) {
    return Achievement(
      id: json['id'],
      name: json['name'],
      description: json['description'] ?? '',
      icon: json['icon'] ?? '🏆',
      criteriaType: json['criteria_type'],
      criteriaValue: json['criteria_value'],
      xpReward: json['xp_reward'] ?? 50,
      unlockedAt: json['unlocked_at'],
    );
  }
  final String id;
  final String name;
  final String description;
  final String icon;
  final String criteriaType;
  final int criteriaValue;
  final int xpReward;
  final String? unlockedAt;

  bool get isUnlocked => unlockedAt != null;
}
