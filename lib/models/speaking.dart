class SpeakingPrompt {
  final String id;
  final String targetText;
  final String translation;
  final String? pronunciationHint;
  final String? exampleAudioUrl;
  final String? imageUrl;
  final int difficulty;
  final int xpReward;
  final int attempts;
  final int bestScore;

  SpeakingPrompt({
    required this.id,
    required this.targetText,
    required this.translation,
    this.pronunciationHint,
    this.exampleAudioUrl,
    this.imageUrl,
    required this.difficulty,
    required this.xpReward,
    required this.attempts,
    required this.bestScore,
  });

  factory SpeakingPrompt.fromJson(Map<String, dynamic> j) => SpeakingPrompt(
        id: j['id'].toString(),
        targetText: j['targetText']?.toString() ?? '',
        translation: j['translation']?.toString() ?? '',
        pronunciationHint: j['pronunciationHint']?.toString(),
        exampleAudioUrl: j['exampleAudioUrl']?.toString(),
        imageUrl: j['imageUrl']?.toString(),
        difficulty: (j['difficulty'] as num?)?.toInt() ?? 1,
        xpReward: (j['xpReward'] as num?)?.toInt() ?? 15,
        attempts: (j['attempts'] as num?)?.toInt() ?? 0,
        bestScore: (j['bestScore'] as num?)?.toInt() ?? 0,
      );
}

class SpeakingSubmission {
  final int id;
  final String audioUrl;
  final int durationMs;
  final String status;
  final int? score;
  final String? feedback;
  final DateTime? submittedAt;

  SpeakingSubmission({
    required this.id,
    required this.audioUrl,
    required this.durationMs,
    required this.status,
    this.score,
    this.feedback,
    this.submittedAt,
  });

  factory SpeakingSubmission.fromJson(Map<String, dynamic> j) =>
      SpeakingSubmission(
        id: (j['id'] as num?)?.toInt() ?? 0,
        audioUrl: j['audioUrl']?.toString() ?? '',
        durationMs: (j['durationMs'] as num?)?.toInt() ?? 0,
        status: j['status']?.toString() ?? 'pending',
        score: (j['score'] as num?)?.toInt(),
        feedback: j['feedback']?.toString(),
        submittedAt: j['submittedAt'] != null
            ? DateTime.tryParse(j['submittedAt'].toString())
            : null,
      );
}
