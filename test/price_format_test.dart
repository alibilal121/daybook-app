import 'package:daybook_app/screens/pro/pro_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('prices are grouped like the website', () {
    expect(groupThousands('20000'), '20,000');
    expect(groupThousands('20'), '20');
    expect(groupThousands('1234567.50'), '1,234,567.50');
    expect(groupThousands('999'), '999');
  });
}
