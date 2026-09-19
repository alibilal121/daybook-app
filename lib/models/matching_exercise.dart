class MatchingPair {
  MatchingPair({
    required this.id,
    required this.leftText,
    required this.rightText,
    this.imageUrl,
    this.audioUrl,
  });

  factory MatchingPair.fromJson(Map<String, dynamic> json) {
    return MatchingPair(
      id: json['id'] as String? ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      leftText: json['leftText'] as String? ?? '',
      rightText: json['rightText'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      audioUrl: json['audioUrl'] as String?,
    );
  }
  final String id;
  final String leftText;
  final String rightText;
  final String? imageUrl;
  final String? audioUrl;

  Map<String, dynamic> toJson() => {
        'id': id,
        'leftText': leftText,
        'rightText': rightText,
        'imageUrl': imageUrl,
        'audioUrl': audioUrl,
      };
}

class MatchingExercise {
  MatchingExercise({
    required this.id,
    required this.title,
    required this.pairs,
    this.xpReward = 10,
  });

  factory MatchingExercise.fromJson(Map<String, dynamic> json) {
    final pairsList = (json['pairs'] as List? ?? [])
        .map((p) => MatchingPair.fromJson(p as Map<String, dynamic>))
        .toList();
    return MatchingExercise(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      pairs: pairsList,
      xpReward: json['xpReward'] as int? ?? 10,
    );
  }
  final String id;
  final String title;
  final List<MatchingPair> pairs;
  final int xpReward;

  List<MatchingPair> get shuffledPairs {
    final list = List.of(pairs);
    list.shuffle();
    return list;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'pairs': pairs.map((p) => p.toJson()).toList(),
        'xpReward': xpReward,
      };
}
