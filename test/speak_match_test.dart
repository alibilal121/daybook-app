import 'package:daybook_app/screens/learning/exercises/speak.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('speech matching ignores punctuation and spaces', () {
    expect(speechMatches('你好吗？', '你好吗'), isTrue);
    expect(speechMatches('谢谢 你。', '谢谢你'), isTrue);
    expect(speechMatches('嗯再见', '再见'), isTrue);
  });

  test('digits from the recogniser match hanzi numbers', () {
    expect(speechMatches('10', '十'), isTrue);
    expect(speechMatches('我3岁', '我三岁'), isTrue);
  });

  test('different words and empty input do not match', () {
    expect(speechMatches('再见', '谢谢'), isFalse);
    expect(speechMatches('', '你'), isFalse);
    expect(speechMatches('你', ''), isFalse);
  });
}
