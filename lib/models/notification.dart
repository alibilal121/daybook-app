class AppNotification {
  AppNotification({
    required this.id,
    this.type = 'generic',
    this.category = 'system',
    this.title = '',
    this.body,
    this.icon,
    this.imageUrl,
    this.actionUrl,
    this.readAt,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as int? ?? 0,
      type: json['type'] as String? ?? 'generic',
      category: json['category'] as String? ?? 'system',
      title: json['title'] as String? ?? '',
      body: json['body'] as String?,
      icon: json['icon'] as String?,
      imageUrl: json['image_url'] as String?,
      actionUrl: json['action_url'] as String?,
      readAt: json['read_at'] != null
          ? DateTime.tryParse(json['read_at'].toString())
          : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  final int id;
  final String type;
  final String category;
  final String title;
  final String? body;
  final String? icon;
  final String? imageUrl;
  final String? actionUrl;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;
}
