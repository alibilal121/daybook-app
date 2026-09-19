class VocabularyItem {
  VocabularyItem({
    required this.id,
    required this.courseId,
    required this.word,
    required this.translation,
    this.pronunciation,
    this.partOfSpeech,
    this.gender,
    this.exampleSentence,
    this.exampleTranslation,
    this.audioUrl,
    this.imageUrl,
    this.tags = const [],
  });

  factory VocabularyItem.fromJson(Map<String, dynamic> j) => VocabularyItem(
        id: j['id'] ?? '',
        courseId: j['courseId'] ?? '',
        word: j['word'] ?? '',
        translation: j['translation'] ?? '',
        pronunciation: j['pronunciation'],
        partOfSpeech: j['partOfSpeech'],
        gender: j['gender'],
        exampleSentence: j['exampleSentence'],
        exampleTranslation: j['exampleTranslation'],
        audioUrl: j['audioUrl'],
        imageUrl: j['imageUrl'],
        tags: (j['tags'] as List? ?? []).map((t) => t.toString()).toList(),
      );
  final String id;
  final String courseId;
  final String word;
  final String translation;
  final String? pronunciation;
  final String? partOfSpeech;
  final String? gender;
  final String? exampleSentence;
  final String? exampleTranslation;
  final String? audioUrl;
  final String? imageUrl;
  final List<String> tags;
}
