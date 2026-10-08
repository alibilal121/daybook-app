import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/core/lesson/option_visuals.dart';

void main() {
  test('words map to picture ids, in English and Arabic', () {
    expect(optionVisualId('Hello'), 'hello');
    expect(optionVisualId('apple'), 'apple');
    expect(optionVisualId('تفاحة'), 'apple');
    expect(optionVisualId('red'), 'red');
    expect(optionVisualId('unknown-word-xyz'), isNull);
  });
  test('only English A1 lessons 1-8 are illustrated', () {
    expect(lessonIsIllustrated('eng-a1-u03-l5'), isTrue);
    expect(lessonIsIllustrated('eng-a1-u03-l9'), isFalse);
    expect(lessonIsIllustrated('spa-a1-u01-l1'), isFalse);
  });
  test('picture urls point to the website', () {
    expect(optionVisualUrl('apple'), 'https://erydu.com/lesson-vocabulary/apple.webp');
  });
}
