/// Both clients read the same home-summary contract. Older payloads used
/// `done`/`target`; current API payloads use lessonsToday/targetLessons.
class TodayGoal {
  const TodayGoal({required this.done, required this.target});
  final int done;
  final int target;

  factory TodayGoal.fromJson(Map<String, dynamic> value) {
    int count(dynamic v) {
      final n = v is num ? v.toInt() : int.tryParse('$v') ?? 0;
      return n < 0 ? 0 : n;
    }

    return TodayGoal(
      done: count(value['lessonsToday'] ?? value['done']),
      target: count(value['targetLessons'] ?? value['target']),
    );
  }
}
