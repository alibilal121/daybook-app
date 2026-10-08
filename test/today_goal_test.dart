import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/screens/dashboard/today_goal.dart';

void main() {
  test('Today displays actual home-summary lesson counts', () {
    final goal = TodayGoal.fromJson({'lessonsToday': 2, 'targetLessons': 3});
    expect(goal.done, 2);
    expect(goal.target, 3);
  });
  test('Legacy counters and numeric strings still work', () {
    final goal = TodayGoal.fromJson({'done': '1', 'target': 5});
    expect(goal.done, 1);
    expect(goal.target, 5);
  });
  test('Missing and invalid counters do not render negative progress', () {
    final goal = TodayGoal.fromJson({'lessonsToday': -1});
    expect(goal.done, 0);
    expect(goal.target, 0);
  });
}
