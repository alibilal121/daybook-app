class Exercise {
  Exercise({
    required this.id,
    required this.lessonId,
    required this.type,
    required this.question,
    this.options,
    required this.correctAnswer,
    this.audioUrl,
    this.imageUrl,
    this.hint,
    required this.difficulty,
    required this.xpReward,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) {
    // Support both camelCase (learningMediaRoutes) and snake_case (tree route)
    String pick(List<String> keys, [String fallback = '']) {
      for (final k in keys) {
        final v = json[k];
        if (v != null) return v.toString();
      }
      return fallback;
    }

    String? pickOpt(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v != null && v.toString().isNotEmpty) return v.toString();
      }
      return null;
    }

    final optionsRaw = json['options'];
    List<String>? options;
    if (optionsRaw is List) {
      options = optionsRaw.map((e) => e.toString()).toList();
    }

    return Exercise(
      id: pick(['id']),
      lessonId: pick(['lessonId', 'lesson_id']),
      type: pick(['type'], 'multiple-choice'),
      question: pick(['question']),
      options: options,
      correctAnswer: pick(['correctAnswer', 'correct_answer']),
      audioUrl: pickOpt(['audioUrl', 'audio_url']),
      imageUrl: pickOpt(['imageUrl', 'image_url']),
      hint: pickOpt(['hint']),
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 1,
      xpReward: (json['xpReward'] ?? json['xp_reward'] as num?)?.toInt() ?? 5,
    );
  }
  final String id;
  final String lessonId;
  final String type;
  final String question;
  final List<String>? options;
  final String correctAnswer;
  final String? audioUrl;
  final String? imageUrl;
  final String? hint;
  final int difficulty;
  final int xpReward;
}
