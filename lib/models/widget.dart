class WidgetModel {
  WidgetModel({
    required this.id,
    required this.widgetId,
    required this.name,
    this.category,
    this.description,
    this.author,
    this.version,
    this.icon,
    this.bundleUrl,
    required this.status,
    this.installedCount = 0,
    this.rating = 0.0,
  });

  factory WidgetModel.fromJson(Map<String, dynamic> json) {
    return WidgetModel(
      id: _parseInt(json['id']),
      widgetId: json['widget_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String?,
      description: json['description'] as String?,
      author: json['author'] as String?,
      version: json['version'] as String?,
      icon: json['icon'] as String?,
      bundleUrl: json['bundle_url'] as String?,
      status: json['status'] as String? ?? 'draft',
      installedCount: _parseInt(json['installed_count']),
      rating: _parseDouble(json['rating']),
    );
  }
  final int id;
  final String widgetId;
  final String name;
  final String? category;
  final String? description;
  final String? author;
  final String? version;
  final String? icon;
  final String? bundleUrl;
  final String status;
  final int installedCount;
  final double rating;

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'widget_id': widgetId,
        'name': name,
        'category': category,
        'description': description,
        'author': author,
        'version': version,
        'icon': icon,
        'bundle_url': bundleUrl,
        'status': status,
        'installed_count': installedCount,
        'rating': rating,
      };
}
