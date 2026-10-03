class Lesson {
  Lesson({
    required this.id,
    required this.unitId,
    required this.title,
    this.titleTarget,
    required this.description,
    required this.orderNumber,
    required this.type,
    required this.xpReward,
    required this.estimatedTime,
  });

  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: json['id'],
      unitId: json['unit_id'],
      title: json['title'],
      titleTarget: json['title_target'] as String?,
      description: json['description'] ?? '',
      orderNumber: json['order_number'] ?? 0,
      type: json['type'] ?? 'regular',
      xpReward: json['xp_reward'] ?? 10,
      estimatedTime: json['estimated_time'] ?? 5,
    );
  }
  final String id;
  final String unitId;
  final String title;
  final String? titleTarget;
  final String description;
  final int orderNumber;
  final String type;
  final int xpReward;
  final int estimatedTime;

  bool get isCheckpoint => type == 'checkpoint';
  bool get isStory => type == 'story';
}
