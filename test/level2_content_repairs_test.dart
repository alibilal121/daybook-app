import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('English answer feedback isolates target text within Arabic', () {
    final docs = jsonDecode(
        File('test/fixtures/english_a2_units03_12_live.json')
            .readAsStringSync()) as List;
    var checked = 0;
    for (final d in docs) {
      for (final l in d['units'][0]['lessons']) {
        for (final e in l['exercises']) {
          if (e['type'] != 'fill-blank') continue;
          final text = e['metadata']['ar']['feedback'] as String;
          expect(text.contains('\u2068'), isTrue, reason: e['id']);
          expect(text.endsWith('\u2069'), isTrue, reason: e['id']);
          checked++;
        }
      }
    }
    expect(checked, 80);
  });
  test('Korean home dialogue answers the house question', () {
    final docs = jsonDecode(File('test/fixtures/all_level2_unit02_live.json')
        .readAsStringSync()) as List;
    final d = docs.singleWhere((d) => d['course_id'] == 'korean-topik2');
    expect(d['story']['lines'][6]['text'], '어떤 집에서 살아요?');
    expect(d['story']['lines'][7]['text'], '정원이 있는 집에서 살아요.');
    expect(d['story']['lines'][7]['translation'], 'أسكن في بيت له حديقة.');
  });
}
