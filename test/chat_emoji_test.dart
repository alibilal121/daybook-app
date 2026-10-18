import 'dart:io';
import 'dart:ui' as ui;

import 'package:daybook_app/widgets/chat/chat_emoji.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all six quick reactions use the created Erydu sheets', () {
    const expected = {
      '❤️': '10',
      '👍': '05',
      '😂': '01',
      '😮': '01',
      '😢': '01',
      '🙏': '05',
    };
    for (final entry in expected.entries) {
      expect(EryduChatEmoji.assetFor(entry.key),
          'assets/erydu-chat/originals/${entry.value}.png');
    }
    expect(EryduChatEmoji.assetFor('❤'), EryduChatEmoji.assetFor('❤️'));
  });

  test('every existing picker emoji has bundled image artwork', () async {
    final source =
        File('lib/widgets/chat/emoji_picker.dart').readAsStringSync();
    final categories = source.substring(source.indexOf('const _categories'),
        source.indexOf('class EmojiPickerSheet'));
    final choices = RegExp("'([^']+)'")
        .allMatches(categories)
        .map((match) => match.group(1)!)
        .where((value) => value.runes.any((rune) => rune > 255))
        .toList();
    expect(choices, hasLength(252));
    final paths = <String>{};
    for (final emoji in choices) {
      final path = EryduChatEmoji.assetFor(emoji);
      expect(path, isNotNull, reason: 'Missing image artwork for $emoji');
      paths.add(path!);
    }
    for (final path in paths) {
      expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0),
          reason: 'Unbundled image: $path');
    }
  });

  test('original sprite sheets decode as square six-by-six images', () async {
    for (final sheet in ['01', '05', '10']) {
      final bytes =
          await rootBundle.load('assets/erydu-chat/originals/$sheet.png');
      final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      expect(frame.image.width, frame.image.height);
      expect(frame.image.width % 6, 0);
      frame.image.dispose();
      codec.dispose();
    }
  });

  testWidgets('reaction images replace native emoji text in the strip',
      (tester) async {
    const values = ['❤️', '👍', '😂', '😮', '😢', '🙏'];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Row(
      children: [for (final emoji in values) EryduChatEmoji(emoji, size: 32)],
    ))));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNWidgets(6));
    for (final value in values) {
      expect(find.text(value), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });
}
