import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/models/gamification.dart';

void main() {
  group('GamificationSummary.fromJson', () {
    test('reads hearts_max (snake_case)', () {
      final s = GamificationSummary.fromJson({
        'gems': 100,
        'streakFreezes': 0,
        'hearts': 8,
        'hearts_max': 10,
        'streak': 5,
        'longestStreak': 12,
        'totalXp': 350,
        'level': 4,
        'xpInLevel': 50,
        'xpForLevel': 100,
        'xpToNext': 50,
      });
      expect(s.hearts, 8);
      expect(s.maxHearts, 10);
    });
    test('admin-set 15 wins over default 5', () {
      final s = GamificationSummary.fromJson({
        'gems': 0,
        'streakFreezes': 0,
        'hearts': 3,
        'hearts_max': 15,
        'streak': 0,
        'longestStreak': 0,
        'totalXp': 0,
        'level': 1,
        'xpInLevel': 0,
        'xpForLevel': 100,
        'xpToNext': 100,
      });
      expect(s.maxHearts, 15);
    });
    test('defaults to 5 when both keys missing', () {
      final s = GamificationSummary.fromJson({});
      expect(s.maxHearts, 5);
      expect(s.hearts, 5);
    });
  });
}
