class PracticeSummary {
  final int mistakesToReview;
  final int legendaryCompleted;
  final int wordsAvailable;

  PracticeSummary({
    required this.mistakesToReview,
    required this.legendaryCompleted,
    required this.wordsAvailable,
  });

  factory PracticeSummary.fromJson(Map<String, dynamic> j) => PracticeSummary(
        mistakesToReview: (j['mistakesToReview'] as num?)?.toInt() ?? 0,
        legendaryCompleted: (j['legendaryCompleted'] as num?)?.toInt() ?? 0,
        wordsAvailable: (j['wordsAvailable'] as num?)?.toInt() ?? 0,
      );

  static final empty = PracticeSummary(
    mistakesToReview: 0,
    legendaryCompleted: 0,
    wordsAvailable: 0,
  );
}

class MistakeItem {
  final int id;
  final String exerciseId;
  final String lessonId;
  final String courseId;
  final String? userAnswer;
  final String? correctAnswer;
  final int wrongCount;
  final int correctStreak;
  final String exerciseType;
  final String question;
  final List<String> options;
  final String? hint;
  final String? imageUrl;
  final String? audioUrl;
  final String lessonTitle;
  final String unitTitle;

  MistakeItem({
    required this.id,
    required this.exerciseId,
    required this.lessonId,
    required this.courseId,
    this.userAnswer,
    this.correctAnswer,
    required this.wrongCount,
    required this.correctStreak,
    required this.exerciseType,
    required this.question,
    required this.options,
    this.hint,
    this.imageUrl,
    this.audioUrl,
    required this.lessonTitle,
    required this.unitTitle,
  });

  factory MistakeItem.fromJson(Map<String, dynamic> j) {
    final opts = j['options'];
    return MistakeItem(
      id: (j['id'] as num?)?.toInt() ?? 0,
      exerciseId: j['exercise_id']?.toString() ?? '',
      lessonId: j['lesson_id']?.toString() ?? '',
      courseId: j['course_id']?.toString() ?? '',
      userAnswer: j['user_answer']?.toString(),
      correctAnswer:
          (j['exercise_correct_answer'] ?? j['correct_answer'])?.toString(),
      wrongCount: (j['wrong_count'] as num?)?.toInt() ?? 1,
      correctStreak: (j['correct_streak'] as num?)?.toInt() ?? 0,
      exerciseType: j['exercise_type']?.toString() ?? 'multiple-choice',
      question: j['question']?.toString() ?? '',
      options: opts is List ? opts.map((e) => e.toString()).toList() : [],
      hint: j['hint']?.toString(),
      imageUrl: j['image_url']?.toString(),
      audioUrl: j['audio_url']?.toString(),
      lessonTitle: j['lesson_title']?.toString() ?? '',
      unitTitle: j['unit_title']?.toString() ?? '',
    );
  }
}

class Guidebook {
  final String? id;
  final String unitId;
  final String title;
  final String grammarNotes;
  final String keyPhrases;
  final String tips;

  Guidebook({
    this.id,
    required this.unitId,
    required this.title,
    required this.grammarNotes,
    required this.keyPhrases,
    required this.tips,
  });

  factory Guidebook.fromJson(Map<String, dynamic> j) => Guidebook(
        id: j['id']?.toString(),
        unitId: j['unitId']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        grammarNotes: j['grammarNotes']?.toString() ?? '',
        keyPhrases: j['keyPhrases']?.toString() ?? '',
        tips: j['tips']?.toString() ?? '',
      );
}

class LegendaryStatus {
  final bool completed;
  final int bestScore;
  final int attempts;

  LegendaryStatus({
    required this.completed,
    required this.bestScore,
    required this.attempts,
  });

  factory LegendaryStatus.fromJson(Map<String, dynamic> j) => LegendaryStatus(
        completed: j['completed'] == true,
        bestScore: (j['bestScore'] as num?)?.toInt() ?? 0,
        attempts: (j['attempts'] as num?)?.toInt() ?? 0,
      );
}
