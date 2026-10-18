import 'helpers/ui_test_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/models/exercise.dart';
import 'package:daybook_app/models/matching_support_labels.dart';
import 'package:daybook_app/screens/learning/exercises/matching.dart';

Exercise exercise(
        {String type = 'matching', List<String>? options, dynamic ar}) =>
    Exercise(
      id: 'same',
      lessonId: 'lesson',
      type: type,
      question: 'Match',
      options: options ?? ['hola', 'hello', 'adiós', 'bye'],
      metadata: {
        'ar': ar ??
            {
              'options': ['hola', 'مرحبًا', 'adiós', 'إلى اللقاء']
            }
      },
      correctAnswer: 'complete',
      difficulty: 1,
      xpReward: 5,
    );

void main() {
  test('Arabic labels leave the canonical exercise and answer untouched', () {
    final e = exercise();
    expect(matchingSupportLabels(e, 'ar'),
        ['hola', 'مرحبًا', 'adiós', 'إلى اللقاء']);
    expect(e.options, ['hola', 'hello', 'adiós', 'bye']);
    expect(e.correctAnswer, 'complete');
    expect(matchingSupportLabels(e, 'en'), isNull);
    expect(matchingSupportLabels(e, 'fr'), isNull);
  });

  test('invalid/incomplete banks and changed target text fall back as a whole',
      () {
    for (final options in [
      ['hola', 'مرحبًا'],
      ['wrong target', 'مرحبًا', 'adiós', 'إلى اللقاء'],
      ['hola', '', 'adiós', 'إلى اللقاء'],
      ['hola', 7, 'adiós', 'إلى اللقاء'],
      ['hola', 'مرحبًا', 'adiós', 'مرحبًا '],
    ]) {
      expect(matchingSupportLabels(exercise(ar: {'options': options}), 'ar'),
          isNull);
    }
    expect(matchingSupportLabels(exercise(ar: 'invalid'), 'ar'), isNull);
    expect(matchingSupportLabels(exercise(options: []), 'ar'), isNull);
    expect(matchingSupportLabels(exercise(options: ['a', 'b', 'orphan']), 'ar'),
        isNull);
  });

  test(
      'answer choices and word-order tiles cannot be translated by this helper',
      () {
    for (final type in [
      'multiple-choice',
      'listening',
      'word-order',
      'fill-blank'
    ]) {
      expect(matchingSupportLabels(exercise(type: type), 'ar'), isNull);
    }
  });

  testWidgets('Arabic RTL shows support meanings but grades original pair IDs',
      (tester) async {
    final completed = <String>[];
    await tester.pumpWidget(withUiLocale(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
          body: MatchingExercise(
              exercise: exercise(), onComplete: completed.add)),
    )));
    await tester.pumpAndSettle();
    expect(find.text('مرحبًا'), findsOneWidget);
    expect(find.text('إلى اللقاء'), findsOneWidget);
    expect(find.text('hello'), findsNothing);
    expect(find.text('hola'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('مرحبًا'))),
        TextDirection.rtl);
    for (var id = 0; id < 2; id++) {
      await tester.tap(find.byKey(ValueKey('match-left-$id')));
      await tester.tap(find.byKey(ValueKey('match-right-$id')));
      await tester.pump();
    }
    expect(completed, ['complete']);
  });

  testWidgets(
      'switching interface language changes labels without resetting pairs',
      (tester) async {
    final completed = <String>[];
    Future<void> show(String lang) => tester.pumpWidget(withUiLocale(MaterialApp(
          locale: Locale(lang),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
              body: MatchingExercise(
                  exercise: exercise(), onComplete: completed.add)),
        )));
    await show('ar');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('match-left-0')));
    await tester.tap(find.byKey(const ValueKey('match-right-0')));
    await tester.pump();
    await show('en');
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);
    expect(find.text('مرحبًا'), findsNothing);
    expect(find.text('1 / 2 matched'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('match-left-1')));
    await tester.tap(find.byKey(const ValueKey('match-right-1')));
    await tester.pump();
    expect(completed, ['complete']);
  });
}
