import 'package:daybook_app/widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('original reaction emojis render as native emoji text',
      (tester) async {
    const values = ['❤️', '👍', '😂', '😮', '😢', '🙏'];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Row(
      children: [for (final emoji in values) EryduEmoji(emoji, size: 32)],
    ))));
    expect(find.byType(Image), findsNothing);
    for (final value in values) {
      expect(find.text(value), findsOneWidget);
    }
  });
}
