class Story {
  Story({
    required this.id,
    this.courseId,
    this.unitId,
    required this.title,
    required this.description,
    this.imageUrl,
    this.imageIndex = 0,
    this.scene,
    this.difficulty = 1,
    this.xpReward = 30,
    this.orderNumber = 0,
    this.titleAr,
    this.descriptionAr,
    this.unitOrder,
    this.available = true,
    this.completed = false,
  });

  // The API sends snake_case (live unit-stories routes) or camelCase (older ones).
  factory Story.fromJson(Map<String, dynamic> j) => Story(
        id: (j['id'] ?? '').toString(),
        courseId: (j['courseId'] ?? j['course_id'])?.toString(),
        unitId: (j['unitId'] ?? j['unit_id'])?.toString(),
        title: (j['title'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        imageUrl: (j['imageUrl'] ?? j['cover_image_url'] ?? j['image_url'])?.toString(),
        imageIndex: ((j['image_index'] ?? j['imageIndex']) as num?)?.toInt() ?? 0,
        scene: j['scene']?.toString(),
        difficulty: (j['difficulty'] as num?)?.toInt() ?? 1,
        xpReward: ((j['xpReward'] ?? j['xp_reward']) as num?)?.toInt() ?? 30,
        orderNumber: ((j['orderNumber'] ?? j['order_number']) as num?)?.toInt() ?? 0,
        titleAr: (j['title_ar'] ?? j['titleAr'])?.toString(),
        descriptionAr: (j['description_ar'] ?? j['descriptionAr'])?.toString(),
        unitOrder: ((j['unit_order'] ?? j['unitOrder']) as num?)?.toInt(),
        // A story is open unless the server says its unit is still locked.
        available: j['available'] != false,
        completed: j['completed'] == true,
      );

  /// Arabic first for Arabic readers, English title as the fallback.
  String titleFor(bool ar) => ar && (titleAr ?? '').isNotEmpty ? titleAr! : title;
  String descriptionFor(bool ar) =>
      ar && (descriptionAr ?? '').isNotEmpty ? descriptionAr! : description;
  final String id;
  final String? courseId;
  final String? unitId;
  final String title;
  final String description;
  final String? imageUrl;
  final int imageIndex; // tile of a shared cover sheet (2 columns x 5 rows)
  final String? scene;
  final int difficulty;
  final int xpReward;
  final int orderNumber;
  final String? titleAr;
  final String? descriptionAr;
  final int? unitOrder;
  final bool available;
  final bool completed;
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
        id: (j['id'] ?? '').toString(),
        speaker: j['speaker']?.toString(),
        speakerImageUrl: (j['speakerImageUrl'] ?? j['speaker_image_url'])?.toString(),
        text: (j['text'] ?? j['line_text'] ?? '').toString(),
        translation: (j['translation'] ?? j['line_translation'])?.toString(),
        audioUrl: (j['audioUrl'] ?? j['audio_url'])?.toString(),
        imageUrl: (j['imageUrl'] ?? j['image_url'])?.toString(),
        orderNumber: ((j['orderNumber'] ?? j['order_number']) as num?)?.toInt() ?? 0,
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

/// One reading-check question (the server never sends the right answer).
class StoryQuestion {
  StoryQuestion({required this.en, this.ar, required this.options, this.optionsAr});

  factory StoryQuestion.fromJson(Map<String, dynamic> j) {
    List<String> list(dynamic v) =>
        v is List ? v.map((e) => e.toString()).toList() : <String>[];
    final en = list(j['options_en']).isNotEmpty ? list(j['options_en']) : list(j['options']);
    return StoryQuestion(
      en: (j['en'] ?? j['question'] ?? '').toString(),
      ar: j['ar']?.toString(),
      options: en,
      optionsAr: list(j['options_ar']).isNotEmpty ? list(j['options_ar']) : null,
    );
  }
  final String en;
  final String? ar;
  final List<String> options;
  final List<String>? optionsAr;

  String textFor(bool ar_) => ar_ && (ar ?? '').isNotEmpty ? ar! : en;
  List<String> optionsFor(bool ar_) => ar_ && optionsAr != null ? optionsAr! : options;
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
    this.titleAr,
    this.descriptionAr,
    this.courseId,
    this.unitId,
    this.unitOrder,
    this.questions = const [],
    this.completed = false,
    this.imageIndex = 0,
    this.scene,
  });

  /// [linesJson] is the separate `/lines` response on the live API; older
  /// servers embed `lines` in the story itself.
  factory StoryDetail.fromJson(Map<String, dynamic> j, {List<dynamic>? linesJson}) =>
      StoryDetail(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        imageUrl: (j['imageUrl'] ?? j['cover_image_url'] ?? j['image_url'])?.toString(),
        audioUrl: (j['audioUrl'] ?? j['audio_url'])?.toString(),
        xpReward: ((j['xpReward'] ?? j['xp_reward']) as num?)?.toInt() ?? 30,
        titleAr: (j['title_ar'] ?? j['titleAr'])?.toString(),
        descriptionAr: (j['description_ar'] ?? j['descriptionAr'])?.toString(),
        courseId: (j['courseId'] ?? j['course_id'])?.toString(),
        unitId: (j['unitId'] ?? j['unit_id'])?.toString(),
        unitOrder: ((j['unit_order'] ?? j['unitOrder']) as num?)?.toInt(),
        completed: j['completed'] == true,
        imageIndex: ((j['image_index'] ?? j['imageIndex']) as num?)?.toInt() ?? 0,
        scene: j['scene']?.toString(),
        questions: (j['questions'] as List? ?? [])
            .map((q) => StoryQuestion.fromJson(Map<String, dynamic>.from(q as Map)))
            .toList(),
        lines: (linesJson ?? (j['lines'] as List? ?? []))
            .map((l) => StoryLine.fromJson(Map<String, dynamic>.from(l as Map)))
            .toList(),
      );
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String? audioUrl;
  final int xpReward;
  final List<StoryLine> lines;
  final String? titleAr;
  final String? descriptionAr;
  final String? courseId;
  final String? unitId;
  final int? unitOrder;
  final List<StoryQuestion> questions;
  final bool completed;
  final int imageIndex;
  final String? scene;

  String titleFor(bool ar) => ar && (titleAr ?? '').isNotEmpty ? titleAr! : title;
}
