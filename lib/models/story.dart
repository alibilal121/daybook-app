class Story {
  Story({
    required this.id,
    this.courseId,
    this.unitId,
    required this.title,
    required this.description,
    this.imageUrl,
    this.difficulty = 1,
    this.xpReward = 30,
    this.orderNumber = 0,
  });

  factory Story.fromJson(Map<String, dynamic> j) => Story(
        id: j['id'] ?? '',
        courseId: j['courseId'],
        unitId: j['unitId'],
        title: j['title'] ?? '',
        description: j['description'] ?? '',
        imageUrl: j['imageUrl'],
        difficulty: (j['difficulty'] as num?)?.toInt() ?? 1,
        xpReward: (j['xpReward'] as num?)?.toInt() ?? 30,
        orderNumber: (j['orderNumber'] as num?)?.toInt() ?? 0,
      );
  final String id;
  final String? courseId;
  final String? unitId;
  final String title;
  final String description;
  final String? imageUrl;
  final int difficulty;
  final int xpReward;
  final int orderNumber;
}

class StoryLine {
  StoryLine({
    required this.id,
    this.speaker,
    this.speakerImageUrl,
    required this.text,
    this.translation,
    this.audioUrl,
    this.imageUrl,
    required this.orderNumber,
  });

  factory StoryLine.fromJson(Map<String, dynamic> j) => StoryLine(
        id: j['id'] ?? '',
        speaker: j['speaker'],
        speakerImageUrl: j['speakerImageUrl'],
        text: j['text'] ?? '',
        translation: j['translation'],
        audioUrl: j['audioUrl'],
        imageUrl: j['imageUrl'],
        orderNumber: (j['orderNumber'] as num?)?.toInt() ?? 0,
      );
  final String id;
  final String? speaker;
  final String? speakerImageUrl;
  final String text;
  final String? translation;
  final String? audioUrl;
  final String? imageUrl;
  final int orderNumber;
}

class StoryDetail {
  StoryDetail({
    required this.id,
    required this.title,
    required this.description,
    this.imageUrl,
    this.audioUrl,
    required this.xpReward,
    required this.lines,
  });

  factory StoryDetail.fromJson(Map<String, dynamic> j) => StoryDetail(
        id: j['id'] ?? '',
        title: j['title'] ?? '',
        description: j['description'] ?? '',
        imageUrl: j['imageUrl'],
        audioUrl: j['audioUrl'],
        xpReward: (j['xpReward'] as num?)?.toInt() ?? 30,
        lines: (j['lines'] as List? ?? [])
            .map((l) => StoryLine.fromJson(l))
            .toList(),
      );
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String? audioUrl;
  final int xpReward;
  final List<StoryLine> lines;
}
