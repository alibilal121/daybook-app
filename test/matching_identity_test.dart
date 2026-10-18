import 'helpers/ui_test_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/models/exercise.dart';
import 'package:daybook_app/models/matching_pair.dart';
import 'package:daybook_app/screens/learning/exercises/matching.dart';

Exercise exercise(String id, List<String> options) => Exercise(
      id: id,
      lessonId: 'lesson',
      type: 'matching',
      question: 'Match',
      options: options,
      correctAnswer: 'complete',
      difficulty: 1,
      xpReward: 5,
    );

void main() {
  test('shuffling preserves original pair identity, including duplicate labels',
      () {
    final pairs = MatchingPair.fromOptions(
        ['hola', 'hello', 'adiós', 'bye', 'hola', 'hello']);
    final shuffled = [pairs[2], pairs[0], pairs[1]];
    expect(shuffled.map((p) => p.id), [2, 0, 1]);
    expect(shuffled.first.id, isNot(pairs.first.id));
    expect(shuffled[1].id, pairs.first.id);
    expect(pairs.map((p) => p.id).toSet().length, 3);
  });

  test('empty and odd banks preserve complete original pairs only', () {
    expect(MatchingPair.fromOptions([]), isEmpty);
    final pairs = MatchingPair.fromOptions(['a', 'b', 'orphan']);
    expect(pairs.length, 1);
    expect(pairs.single.right, 'b');
  });

  testWidgets('every correct pair succeeds regardless of shuffled positions',
      (tester) async {
    final completions = <String>[];
    await tester.pumpWidget(withUiLocale(MaterialApp(
        home: Scaffold(
            body: MatchingExercise(
      exercise: exercise('one', ['hola', 'hello', 'adiós', 'bye', 'sí', 'yes']),
      onComplete: completions.add,
    )))));
    for (var id = 0; id < 3; id++) {
      await tester.tap(find.byKey(ValueKey('match-left-$id')));
      await tester.tap(find.byKey(ValueKey('match-right-$id')));
      await tester.pump();
    }
    expect(completions, ['complete']);
    expect(find.text('3 / 3 matched'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('match-right-2')));
    await tester.pump();
    expect(completions.length, 1);
  });

  testWidgets('wrong pair is rejected; matching duplicates are separate tiles',
      (tester) async {
    final completions = <String>[];
    await tester.pumpWidget(withUiLocale(MaterialApp(
        home: Scaffold(
            body: MatchingExercise(
      exercise: exercise('duplicates', ['hola', 'hello', 'hola', 'hello']),
      onComplete: completions.add,
    )))));
    await tester.tap(find.byKey(const ValueKey('match-left-0')));
    await tester.tap(find.byKey(const ValueKey('match-right-1')));
    await tester.pump();
    expect(find.text('1 mistake'), findsOneWidget);
    expect(completions, isEmpty);
    await tester.pump(const Duration(milliseconds: 301));
    for (var id = 0; id < 2; id++) {
      await tester.tap(find.byKey(ValueKey('match-left-$id')));
      await tester.tap(find.byKey(ValueKey('match-right-$id')));
      await tester.pump();
    }
    expect(completions, ['complete']);
  });

  testWidgets('new exercise resets progress and ignores old delayed rejection',
      (tester) async {
    final completions = <String>[];
    Future<void> show(String id) => tester.pumpWidget(withUiLocale(MaterialApp(
            home: Scaffold(
                body: MatchingExercise(
          exercise: exercise(id, ['a', 'A', 'b', 'B']),
          onComplete: completions.add,
        )))));
    await show('old');
    await tester.tap(find.byKey(const ValueKey('match-left-0')));
    await tester.tap(find.byKey(const ValueKey('match-right-1')));
    await tester.pump();
    await show('new');
    await tester.tap(find.byKey(const ValueKey('match-left-1')));
    await tester.pump(const Duration(milliseconds: 301));
    await tester.tap(find.byKey(const ValueKey('match-right-1')));
    await tester.pump();
    expect(find.text('1 / 2 matched'), findsOneWidget);
    expect(find.text('1 mistake'), findsNothing);
  });
}
