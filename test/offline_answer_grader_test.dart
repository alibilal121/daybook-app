import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/screens/learning/services/offline_answer_grader.dart';

void main() {
  test('accepts punctuation and case differences', () {
    expect(
        gradeOfflineAnswer(
            answer: ' HELLO! ',
            correctAnswer: 'Hello.',
            type: 'multiple-choice'),
        isTrue);
  });
  test('normalizes curly apostrophes and whitespace', () {
    expect(
        gradeOfflineAnswer(
            answer: 'I’d  like it.',
            correctAnswer: "I'd like it!",
            type: 'translate'),
        isTrue);
  });
  test('word-order tiles may omit spaces', () {
    expect(
        gradeOfflineAnswer(
            answer: 'Iamastudent',
            correctAnswer: 'I am a student.',
            type: 'word-order'),
        isTrue);
  });
  test('honors additional accepted answers from server metadata', () {
    expect(
        gradeOfflineAnswer(
            answer: 'Hi!',
            correctAnswer: 'Hello',
            type: 'translate',
            metadata: {
              'accepted': ['Hi', 'Hey']
            }),
        isTrue);
  });
  test('does not accept different letters', () {
    expect(
        gradeOfflineAnswer(
            answer: 'I am a teacher',
            correctAnswer: 'I am a student',
            type: 'word-order'),
        isFalse);
  });
}
