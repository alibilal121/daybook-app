import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/models/course.dart';
import 'package:daybook_app/models/exercise.dart';
import 'package:daybook_app/models/lesson.dart';
import 'package:daybook_app/models/unit.dart';
import 'package:daybook_app/models/story.dart';
import 'package:daybook_app/models/practice.dart';
import 'package:daybook_app/widgets/lesson/challenge.dart';
import 'package:daybook_app/screens/learning/services/offline_answer_grader.dart';

void main() {
  final courses = jsonDecode(
          File('test/fixtures/all_level2_unit01_live.json').readAsStringSync())
      as List;
  test('all nine second-level course IDs and scripts are represented', () {
    expect(courses.map((d) => d['course_id']).toSet(), {
      'english-a2',
      'spanish-a2',
      'french-a2',
      'german-a2',
      'turkish-a2',
      'arabic-a2',
      'chinese-hsk2',
      'japanese-n4',
      'korean-topik2'
    });
    expect(courses.expand((d) => d['units'][0]['lessons'] as List).length, 35);
  });
  for (final d in courses) {
    final id = d['course_id'] as String;
    final rawUnit = Map<String, dynamic>.from(d['units'][0]);
    final exercises = (rawUnit['lessons'] as List)
        .expand((l) => l['exercises'] as List)
        .map((e) => Exercise.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    test('$id loads supported lesson types, translations and actor recordings',
        () {
      final course = Course.fromJson(
          {...Map<String, dynamic>.from(d['course']), 'units_count': 1});
      final unit = Unit.fromJson(rawUnit);
      expect(course.isLanguageCourse, isTrue);
      expect(course.unitCount, 1);
      expect(unit.orderNumber, 1);
      final lessons = (rawUnit['lessons'] as List)
          .map((l) => Lesson.fromJson(Map<String, dynamic>.from(l)))
          .toList();
      expect(lessons.length, id == 'english-a2' ? 3 : 4);
      expect(lessons.last.type, 'checkpoint');
      expect(exercises.length, id == 'english-a2' ? 36 : 48);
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
        expect(e.metadata['lang'], d['locale']);
        expect(e.metadata['vocab_ids'], isNotEmpty);
        expect((e.metadata['ar'] as Map)['question'], isNotEmpty);
        if (e.type == 'listening' || e.type == 'speak') {
          expect(e.audioUrl, isNotEmpty);
          expect(e.metadata['audio_slow_url'], isNotEmpty);
        }
      }
      final story = Story.fromJson(Map<String, dynamic>.from(d['story']));
      expect(story.titleFor(true), isNotEmpty);
      final cast = <String, String>{};
      for (final raw in d['story']['lines'] as List) {
        final line = StoryLine.fromJson(
            {...Map<String, dynamic>.from(raw), 'order_number': raw['order']});
        expect(line.translation, isNotEmpty);
        expect(line.audioUrl, isNotEmpty);
        final speaker = raw['speaker'] as String,
            voice = raw['voice_id'] as String;
        if (cast.containsKey(speaker)) expect(cast[speaker], voice);
        cast[speaker] = voice;
      }
      expect(cast.length, 2);
      expect(cast.values.toSet().length, 2);
      final raw = d['guidebook'] as Map;
      for (final ar in [false, true]) {
        final guide = Guidebook.fromJson({
          'id': raw['id'],
          'unitId': raw['unit_id'],
          'title': raw[ar ? 'title_ar' : 'title'],
          'grammarNotes': raw[ar ? 'grammar_notes_ar' : 'grammar_notes'],
          'keyPhrases': raw[ar ? 'key_phrases_ar' : 'key_phrases'],
          'tips': raw[ar ? 'tips_ar' : 'tips']
        });
        expect(guide.grammarNotes, isNotEmpty);
        expect(guide.keyPhrases, isNotEmpty);
        expect((guide.tips as List).first['image_url'], isNotEmpty);
      }
    });
    test(
        '$id offline grading agrees with canonical answers and rejects distractors',
        () {
      for (final e in exercises.where((e) => e.type != 'matching')) {
        bool grade(String answer) => gradeOfflineAnswer(
            answer: answer,
            correctAnswer: e.correctAnswer,
            type: e.type,
            metadata: e.metadata);
        expect(grade(e.correctAnswer), isTrue, reason: e.id);
        expect(grade('__wrong_answer__'), isFalse, reason: e.id);
        if ({'multiple-choice', 'listening', 'fill-blank', 'true-false'}
            .contains(e.type)) {
          for (final option in e.options!) {
            expect(grade(option), option == e.correctAnswer, reason: e.id);
          }
        }
        if (e.type == 'word-order') {
          final tiles =
              (e.metadata['word_order_tokens'] as List).cast<String>();
          expect(grade(tiles.join(' ')), isTrue, reason: e.id);
          expect(grade(tiles.reversed.join(' ')), isFalse, reason: e.id);
        }
      }
    });
    testWidgets(
        '$id choices render at narrow width in Arabic and English directions',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      final e = exercises.firstWhere((e) => e.type == 'multiple-choice');
      for (final dir in [TextDirection.rtl, TextDirection.ltr]) {
        await tester.pumpWidget(MaterialApp(
            home: Directionality(
                textDirection: dir,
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
        expect(tester.takeException(), isNull, reason: id);
        for (final option in e.options!) {
          expect(find.text(option), findsOneWidget);
        }
      }
      await tester.binding.setSurfaceSize(null);
    });
  }
}
