class Course {
  Course({
    required this.id,
    required this.language,
    required this.name,
    required this.description,
    required this.icon,
    required this.level,
    this.imageUrl,
    this.audioUrl,
    this.unitCount,
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: json['id'],
      language: json['language'],
      name: json['name'],
      description: json['description'] ?? '',
      icon: json['icon'] ?? '📚',
      level: json['level'] ?? 'Beginner',
      imageUrl: json['image_url'],
      audioUrl: json['audio_url'],
      unitCount: json['units_count'] == null
          ? null
          : int.tryParse(json['units_count'].toString()),
    );
  }

  /// The reserved school gateway is not a language course.
  bool get isLanguageCourse => id != 'school';

  final String id;
  final String language;
  final String name;
  final String description;
  final String icon;
  final String level;
  final String? imageUrl;
  final String? audioUrl;

  /// Count supplied by the API. Null means unknown, not zero.
  final int? unitCount;
}
