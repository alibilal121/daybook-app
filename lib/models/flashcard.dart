class Flashcard {
  Flashcard({
    required this.id,
    required this.front,
    required this.back,
    this.imageUrl,
    this.audioUrl,
  });

  factory Flashcard.fromJson(Map<String, dynamic> json) {
    return Flashcard(
      id: json['id'] as String? ?? '',
      front: json['front'] as String? ?? '',
      back: json['back'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      audioUrl: json['audioUrl'] as String?,
    );
  }
  final String id;
  final String front;
  final String back;
  final String? imageUrl;
  final String? audioUrl;

  Map<String, dynamic> toJson() => {
        'id': id,
        'front': front,
        'back': back,
        'imageUrl': imageUrl,
        'audioUrl': audioUrl,
      };
}

class FlashcardSet {
  FlashcardSet({
    required this.id,
    required this.title,
    required this.cards,
    this.xpReward = 20,
  });

  factory FlashcardSet.fromJson(Map<String, dynamic> json) {
    final cardsList = (json['cards'] as List? ?? [])
        .map((c) => Flashcard.fromJson(c as Map<String, dynamic>))
        .toList();
    return FlashcardSet(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      cards: cardsList,
      xpReward: json['xpReward'] as int? ?? 20,
    );
  }
  final String id;
  final String title;
  final List<Flashcard> cards;
  final int xpReward;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'cards': cards.map((c) => c.toJson()).toList(),
        'xpReward': xpReward,
      };
}
