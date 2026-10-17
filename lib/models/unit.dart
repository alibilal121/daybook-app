class Unit {
  Unit({
    required this.id,
    required this.courseId,
    required this.title,
    required this.description,
    required this.orderNumber,
    required this.vocabCount,
    this.illustrationUrl,
  });

  factory Unit.fromJson(Map<String, dynamic> json) {
    return Unit(
      id: json['id'],
      courseId: json['course_id'],
      title: json['title'],
      description: json['description'] ?? '',
      orderNumber: json['order_number'] ?? 0,
      vocabCount: json['vocab_count'] ?? 0,
      illustrationUrl: json['illustration_url']?.toString(),
    );
  }
  final String id;
  final String courseId;
  final String title;
  final String description;
  final int orderNumber;
  final int vocabCount;
  final String? illustrationUrl;
}
