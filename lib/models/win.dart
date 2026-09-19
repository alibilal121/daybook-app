class Win {
  Win({
    required this.id,
    required this.text,
    required this.date,
    this.done = false,
  });

  factory Win.fromJson(Map<String, dynamic> json) {
    return Win(
      id: json['id'],
      text: json['text'],
      date: json['date'],
      done: json['done'] ?? false,
    );
  }
  final String id;
  final String text;
  final String date;
  bool done;

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'date': date,
        'done': done,
      };
}
