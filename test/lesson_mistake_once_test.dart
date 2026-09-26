import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Guard against a regression: two branches once both added a
// "record mistake" call, so every wrong answer was counted twice.
void main() {
  test('exercise screen posts /practice/mistakes from exactly one place', () {
    final src = File('lib/screens/learning/exercise_screen.dart').readAsStringSync();
    expect(RegExp(r'\.recordMistake\(').allMatches(src).length, 1,
        reason: 'PracticeProvider.recordMistake must be called only from _recordMistake');
    expect(src.contains("post('/practice/mistakes'"), isFalse,
        reason: 'post mistakes through PracticeProvider, not directly');
  });
}
