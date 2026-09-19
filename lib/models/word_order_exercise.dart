class WordOrderExercise {
  WordOrderExercise({
    required this.id,
    required this.title,
    required this.correctSentence,
    required this.shuffledWords,
    this.xpReward = 15,
  });

  factory WordOrderExercise.fromJson(Map<String, dynamic> json) {
    final correct = json['correctSentence'] as String? ?? '';
    final words = correct.split(' ');
    final shuffled = List<String>.from(words);
    shuffled.shuffle();
    return WordOrderExercise(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      correctSentence: correct,
      shuffledWords: shuffled,
      xpReward: json['xpReward'] as int? ?? 15,
    );
  }
  final String id;
  final String title;
  final String correctSentence;
  final List<String> shuffledWords;
  final int xpReward;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'correctSentence': correctSentence,
        'shuffledWords': shuffledWords,
        'xpReward': xpReward,
      };
}
