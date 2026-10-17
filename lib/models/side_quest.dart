class SideQuest {
  final String id;
  final String title;
  final String description;
  final String? titleAr;
  final String? descriptionAr;
  final String icon;
  final int timeLimitSeconds;
  final int exerciseCount;
  final int xpReward;
  final bool completed;
  final int bestScore;
  final int attempts;

  SideQuest({
    required this.id,
    required this.title,
    required this.description,
    this.titleAr,
    this.descriptionAr,
    required this.icon,
    required this.timeLimitSeconds,
    required this.exerciseCount,
    required this.xpReward,
    required this.completed,
    required this.bestScore,
    required this.attempts,
  });

  String localizedTitle(String lang) =>
      lang == 'ar' && (titleAr?.trim().isNotEmpty ?? false) ? titleAr! : title;

  String localizedDescription(String lang) =>
      lang == 'ar' && (descriptionAr?.trim().isNotEmpty ?? false)
          ? descriptionAr!
          : description;

  factory SideQuest.fromJson(Map<String, dynamic> j) => SideQuest(
        id: j['id'].toString(),
        title: j['title']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
        titleAr: j['title_ar']?.toString(),
        descriptionAr: j['description_ar']?.toString(),
        icon: j['icon']?.toString() ?? '⚡',
        timeLimitSeconds: (j['timeLimitSeconds'] as num?)?.toInt() ?? 90,
        exerciseCount: (j['exerciseCount'] as num?)?.toInt() ?? 5,
        xpReward: (j['xpReward'] as num?)?.toInt() ?? 40,
        completed: j['completed'] == true,
        bestScore: (j['bestScore'] as num?)?.toInt() ?? 0,
        attempts: (j['attempts'] as num?)?.toInt() ?? 0,
      );
}

class SideQuestExercise {
  final String id;
  final String type;
  final String question;
  final List<String> options;
  final String correctAnswer;
  final String? imageUrl;
  final String? audioUrl;
  final String? hint;

  SideQuestExercise({
    required this.id,
    required this.type,
    required this.question,
    required this.options,
    required this.correctAnswer,
    this.imageUrl,
    this.audioUrl,
    this.hint,
  });

  factory SideQuestExercise.fromJson(Map<String, dynamic> j) {
    final opts = j['options'];
    return SideQuestExercise(
      id: j['id'].toString(),
      type: j['type']?.toString() ?? 'multiple-choice',
      question: j['question']?.toString() ?? '',
      options: opts is List ? opts.map((e) => e.toString()).toList() : [],
      correctAnswer: j['correctAnswer']?.toString() ?? '',
      imageUrl: j['imageUrl']?.toString(),
      audioUrl: j['audioUrl']?.toString(),
      hint: j['hint']?.toString(),
    );
  }
}

class SideQuestSession {
  final SideQuest quest;
  final List<SideQuestExercise> exercises;

  SideQuestSession({required this.quest, required this.exercises});

  factory SideQuestSession.fromJson(Map<String, dynamic> j) => SideQuestSession(
        quest: SideQuest.fromJson(j['quest'] as Map<String, dynamic>),
        exercises: (j['exercises'] as List? ?? [])
            .map((e) => SideQuestExercise.fromJson(e))
            .toList(),
      );
}

class SideQuestResult {
  final int score;
  final int xpEarned;
  final bool completed;

  SideQuestResult({
    required this.score,
    required this.xpEarned,
    required this.completed,
  });

  factory SideQuestResult.fromJson(Map<String, dynamic> j) => SideQuestResult(
        score: (j['score'] as num?)?.toInt() ?? 0,
        xpEarned: (j['xpEarned'] as num?)?.toInt() ?? 0,
        completed: j['completed'] == true,
      );
}
