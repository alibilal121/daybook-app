class Task {
  Task({
    required this.id,
    required this.text,
    required this.priority,
    this.done = false,
    required this.addedDate,
    this.doneDate,
    this.carryCount = 0,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'],
      text: json['text'],
      priority: json['priority'] ?? 'med',
      done: json['done'] ?? false,
      addedDate: json['addedDate'] ?? DateTime.now().toIso8601String(),
      doneDate: json['doneDate'],
      carryCount: json['carryCount'] ?? 0,
    );
  }
  final String id;
  final String text;
  final String priority;
  bool done;
  final String addedDate;
  String? doneDate;
  int carryCount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'priority': priority,
        'done': done,
        'addedDate': addedDate,
        'doneDate': doneDate,
        'carryCount': carryCount,
      };
}
