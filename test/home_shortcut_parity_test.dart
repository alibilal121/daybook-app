import 'package:daybook_app/widgets/daybook_ui/daybook_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Flutter Home shortcuts use the same four destinations as React', () {
    expect([
      DayDest.practice.route,
      DayDest.roleplay.route,
      DayDest.stories.route,
      DayDest.friends.route,
    ], [
      '/practice/quests',
      '/practice/roleplay',
      '/learn/stories',
      '/social/friends',
    ]);
  });
}
