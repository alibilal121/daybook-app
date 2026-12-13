import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/models/exercise.dart';
import 'package:daybook_app/models/lesson.dart';
import 'package:daybook_app/models/unit.dart';
import 'package:daybook_app/models/practice.dart';
import 'package:daybook_app/models/story.dart';
import 'package:daybook_app/widgets/lesson/challenge.dart';
import 'package:daybook_app/screens/learning/services/offline_answer_grader.dart';

void main() {
  final fixture =
      jsonDecode(File('test/fixtures/english_u12_live.json').readAsStringSync())
          as Map<String, dynamic>;
  final rawUnit = Map<String, dynamic>.from(fixture['units'][0]);
  final rawLessons = rawUnit['lessons'] as List;
  final exercises = rawLessons
      .expand((l) => (l['exercises'] as List))
      .map((e) => Exercise.fromJson(Map<String, dynamic>.from(e)))
      .toList();
  test(
      'final A1 unit retains order, four lessons and all playable exercise types',
      () {
    final unit = Unit.fromJson(rawUnit);
    expect(unit.id, 'eng-a1-u12');
    expect(unit.orderNumber, 12);
    expect(unit.vocabCount, 41);
    final lessons = rawLessons
        .map((l) => Lesson.fromJson(Map<String, dynamic>.from(l)))
        .toList();
    expect(lessons.map((l) => l.orderNumber), [1, 2, 3, 4]);
    expect(lessons.last.type, 'checkpoint');
    expect(exercises.length, 48);
    expect(exercises.map((e) => e.type).toSet(), {
      'multiple-choice',
      'listening',
      'fill-blank',
      'word-order',
      'matching',
      'true-false',
      'speak'
    });
    for (final e in exercises) {
      expect(e.metadata['lang'], 'en-US');
      expect(e.metadata['vocab_ids'], isNotEmpty);
      expect((e.metadata['ar'] as Map)['question'], isNotEmpty);
      if (e.type == 'listening' || e.type == 'speak') {
        expect(
            e.audioUrl, startsWith('https://media.example.invalid/media/audio/'));
        expect(e.metadata['audio_slow_url'], isNot(e.audioUrl));
      }
    }
  });
  test('all canonical answers pass offline and distractors remain wrong', () {
    for (final e in exercises.where((e) => e.type != 'matching')) {
      expect(
          gradeOfflineAnswer(
              answer: e.correctAnswer,
              correctAnswer: e.correctAnswer,
              type: e.type,
              metadata: e.metadata),
          true,
          reason: e.id);
      if ({'multiple-choice', 'listening', 'fill-blank', 'true-false'}
          .contains(e.type)) {
        for (final option in e.options!) {
          expect(
              gradeOfflineAnswer(
                  answer: option,
                  correctAnswer: e.correctAnswer,
                  type: e.type,
                  metadata: e.metadata),
              option == e.correctAnswer,
              reason: e.id);
        }
      }
    }
  });
  test(
      'word-order punctuation and polite alternatives agree with server grading',
      () {
    for (final e in exercises.where((e) => e.type == 'word-order')) {
      final tokens = (e.metadata['word_order_tokens'] as List).cast<String>();
      expect(
          gradeOfflineAnswer(
              answer: tokens.join(' '),
              correctAnswer: e.correctAnswer,
              type: e.type,
              metadata: e.metadata),
          true);
      expect(
          gradeOfflineAnswer(
              answer: tokens.reversed.join(' '),
              correctAnswer: e.correctAnswer,
              type: e.type,
              metadata: e.metadata),
          false);
      for (final alt in (e.metadata['accepted'] as List? ?? [])) {
        expect(
            gradeOfflineAnswer(
                answer: alt.toString(),
                correctAnswer: e.correctAnswer,
                type: e.type,
                metadata: e.metadata),
            true);
      }
    }
  });
  test('both support languages retain guidebook pictures and recordings', () {
    final raw = fixture['guidebook'] as Map;
    for (final ar in [false, true]) {
      final guide = Guidebook.fromJson({
        'id': raw['id'],
        'unitId': raw['unit_id'],
        'title': raw[ar ? 'title_ar' : 'title'],
        'grammarNotes': raw[ar ? 'grammar_notes_ar' : 'grammar_notes'],
        'keyPhrases': raw[ar ? 'key_phrases_ar' : 'key_phrases'],
        'tips': raw[ar ? 'tips_ar' : 'tips']
      });
      expect(guide.title, isNotEmpty);
      expect(guide.keyPhrases.length, 12);
      expect(
          (guide.keyPhrases as List)
              .where((p) => p['image_url'] != null)
              .length,
          8);
      expect((guide.tips as List).first['type'], 'unit-cover');
      for (final p in guide.keyPhrases as List) {
        expect(p['audio_url'], isNotEmpty);
        expect(p['audio_slow_url'], isNotEmpty);
      }
    }
  });
  test(
      'story reader receives twenty ordered translated audio lines and four questions',
      () {
    final raw = fixture['story'] as Map;
    final story = Story.fromJson(Map<String, dynamic>.from(raw));
    expect(story.titleFor(true), 'صباح في المدينة');
    expect(story.imageUrl, endsWith('cafe.png'));
    final lines = (raw['lines'] as List)
        .map((l) => StoryLine.fromJson(
            {...Map<String, dynamic>.from(l), 'order_number': l['order']}))
        .toList();
    expect(lines.length, 20);
    expect(lines.map((l) => l.orderNumber), List.generate(20, (i) => i + 1));
    for (final line in lines) {
      expect(line.text, isNotEmpty);
      expect(line.translation, isNotEmpty);
      expect(line.audioUrl, isNotEmpty);
    }
    for (final rawQ in raw['questions'] as List) {
      final q = StoryQuestion.fromJson(Map<String, dynamic>.from(rawQ));
      expect(q.ar, isNotEmpty);
      expect(q.options.length, q.optionsAr!.length);
    }
    expect(raw['questions'].length, 4);
  });
  testWidgets('long review choices render at phone width in RTL and LTR',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final e = exercises.firstWhere((e) =>
        e.type == 'multiple-choice' && e.options!.any((s) => s.length > 22));
    for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
      await tester.pumpWidget(MaterialApp(
          home: Directionality(
              textDirection: direction,
              child: Scaffold(
                  body: SingleChildScrollView(
                      child: Challenge(
                          options: [
                    for (var i = 0; i < e.options!.length; i++)
                      ChallengeOption(id: '$i', text: e.options![i])
                  ],
                          selectedId: null,
                          status: null,
                          onSelect: (_) {},
                          disabled: false))))));
      await tester.pump();
      expect(tester.takeException(), isNull);
      for (final option in e.options!) {
        expect(find.text(option), findsOneWidget);
      }
    }
    await tester.binding.setSurfaceSize(null);
  });
}
