import 'package:daybook_app/models/exercise.dart';
import 'package:flutter_test/flutter_test.dart';

// Lesson Studio saves 'match' and 'speaking'; the lesson widgets render
// 'matching' and 'speak'. The model maps the old names.
void main() {
  test('studio type names map to renderer names', () {
    expect(Exercise.fromJson({'id': '1', 'type': 'match'}).type, 'matching');
    expect(Exercise.fromJson({'id': '2', 'type': 'speaking'}).type, 'speak');
    expect(Exercise.fromJson({'id': '3', 'type': 'Match'}).type, 'matching');
    expect(Exercise.fromJson({'id': '4', 'type': 'multiple-choice'}).type, 'multiple-choice');
    expect(Exercise.fromJson({'id': '5'}).type, 'multiple-choice');
  });
}
