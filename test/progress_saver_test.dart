import 'package:daybook_app/screens/library/progress_saver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sends the latest position when the reader closes', () async {
    final sent = <List<Object?>>[];
    final s = ProgressSaver((pos, pct) async => sent.add([pos, pct]));
    s.update({'page': 3}, 10);
    s.update({'page': 7}, 40);
    s.dispose();
    expect(sent, [
      [{'page': 7}, 40]
    ]);
  });

  test('does not send twice when nothing changed', () async {
    var n = 0;
    final s = ProgressSaver((pos, pct) async => n++);
    s.update({'scroll': 0.5}, 50);
    s.flush();
    s.flush();
    s.dispose();
    expect(n, 1);
  });

  test('positionOf only accepts maps', () {
    expect(positionOf({'page': 2}), {'page': 2});
    expect(positionOf('x'), isNull);
    expect(positionOf(null), isNull);
  });
}
