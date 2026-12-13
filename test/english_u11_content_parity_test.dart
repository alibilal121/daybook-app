import 'dart:convert';
import 'dart:io';
import 'package:daybook_app/models/exercise.dart';
import 'package:daybook_app/models/lesson.dart';
import 'package:daybook_app/models/unit.dart';
import 'package:daybook_app/models/practice.dart';
import 'package:daybook_app/screens/learning/services/offline_answer_grader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fixture =
      jsonDecode(File('test/fixtures/english_u11_live.json').readAsStringSync())
          as Map<String, dynamic>;
  final rawUnit = Map<String, dynamic>.from(fixture['units'][0]);
  final rawLessons = rawUnit['lessons'] as List;
  test(
      'live English Unit 11 loads as four ordered lessons with all supported types',
      () {
    final unit = Unit.fromJson(rawUnit);
    expect(unit.id, 'eng-a1-u11');
    expect(unit.orderNumber, 11);
    expect(unit.vocabCount, 28);
    final lessons = rawLessons
        .map((row) => Lesson.fromJson(Map<String, dynamic>.from(row)))
        .toList();
    expect(lessons.map((lesson) => lesson.orderNumber), [1, 2, 3, 4]);
    expect(lessons.last.type, 'checkpoint');
    final exercises = <Exercise>[];
    for (final rawLesson in rawLessons) {
      final list = (rawLesson['exercises'] as List)
          .map((row) => Exercise.fromJson(Map<String, dynamic>.from(row)))
          .toList();
      expect(list.length, 12);
      exercises.addAll(list);
    }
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
        expect(e.metadata['audio_text'], isNotEmpty);
      }
      if (e.type == 'matching') expect(e.options!.length.isEven, true);
      if (e.type == 'word-order') {
        expect(
            gradeOfflineAnswer(
                answer: (e.metadata['word_order_tokens'] as List).join(' '),
                correctAnswer: e.correctAnswer,
                type: e.type,
                metadata: e.metadata),
            isTrue);
      }
    }
  });
  test(
      'alternative polite English word order is accepted on mobile as on the API',
      () {
    final raw = (rawLessons[2]['exercises'] as List)
        .firstWhere((e) => e['type'] == 'word-order');
    final exercise = Exercise.fromJson(Map<String, dynamic>.from(raw));
    expect(
        gradeOfflineAnswer(
            answer: 'Can you please help me?',
            correctAnswer: exercise.correctAnswer,
            type: exercise.type,
            metadata: exercise.metadata),
        isTrue);
  });
  test(
      'both interface languages can read the guidebook without technical metadata in grammar',
      () {
    final raw = fixture['guidebook'] as Map;
    for (final arabic in [false, true]) {
      final guide = Guidebook.fromJson({
        'id': raw['id'],
        'unitId': raw['unit_id'],
        'title': raw[arabic ? 'title_ar' : 'title'],
        'grammarNotes': raw[arabic ? 'grammar_notes_ar' : 'grammar_notes'],
        'keyPhrases': raw[arabic ? 'key_phrases_ar' : 'key_phrases'],
        'tips': raw[arabic ? 'tips_ar' : 'tips'],
      });
      expect(guide.title, isNotEmpty);
      expect(guide.grammarNotes, isA<String>());
      expect(guide.grammarNotes.toString(), isNot(contains('audio_url')));
      expect(guide.keyPhrases.length, 12);
      expect(guide.tips.length, 5);
      expect((guide.tips.first as Map)['type'], 'unit-cover');
      expect((guide.tips.first as Map)['image_url'], endsWith('hotel.png'));
      expect(
          guide.keyPhrases
              .where((p) => p is Map && p['image_url'] != null)
              .length,
          8);
    }
  });
}
