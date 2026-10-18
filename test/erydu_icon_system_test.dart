import 'helpers/ui_test_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/widgets/brand/erydu_icons.dart';
import 'package:daybook_app/widgets/learning/hearts_display.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  testWidgets('semantic artwork is a 2D Lucide icon, never an asset image',
      (tester) async {
    await tester.pumpWidget(withUiLocale(const MaterialApp(
      home: Scaffold(body: EryduArt('heart_broken', size: 80)),
    )));
    expect(find.byIcon(LucideIcons.heartCrack), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('React-compatible UI symbols retain Lucide shapes',
      (tester) async {
    await tester.pumpWidget(withUiLocale(const MaterialApp(
      home: Scaffold(
        body: Column(children: [
          EryduArt('trophy'),
          EryduArt('gem'),
          EryduBadgeIcon('🔥'),
        ]),
      ),
    )));
    expect(find.byIcon(LucideIcons.trophy), findsOneWidget);
    expect(find.byIcon(LucideIcons.gem), findsOneWidget);
    expect(find.byIcon(LucideIcons.flame), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('chat reaction renders genuine Unicode without image lookups',
      (tester) async {
    await tester.pumpWidget(withUiLocale(const MaterialApp(
      home: Scaffold(body: EryduEmoji('❤️')),
    )));
    expect(find.text('❤️'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('subject icons stay meaningful and course flags stay readable',
      (tester) async {
    await tester.pumpWidget(withUiLocale(const MaterialApp(
      home: Scaffold(
        body: Column(children: [
          EryduBadgeIcon('🧮'),
          EryduBadgeIcon('🧬'),
          EryduBadgeIcon('🇯🇵'),
        ]),
      ),
    )));
    expect(find.byIcon(LucideIcons.calculator), findsOneWidget);
    expect(find.byIcon(LucideIcons.dna), findsOneWidget);
    expect(find.text('🇯🇵'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Lucide symbols do not alter existing navigation icons',
      (tester) async {
    await tester.pumpWidget(withUiLocale(const MaterialApp(
      home: Scaffold(body: EryduSymbol(icon: LucideIcons.trophy, size: 42)),
    )));
    expect(find.byIcon(LucideIcons.trophy), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('ten full-size hearts wrap on narrow phones', (tester) async {
    await tester.pumpWidget(withUiLocale(const MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 240,
          child: HeartsDisplay(hearts: 6, maxHearts: 10, size: 27),
        ),
      ),
    )));
    expect(find.byIcon(LucideIcons.heart), findsNWidgets(10));
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a 99-heart admin cap uses a compact summary', (tester) async {
    await tester.pumpWidget(withUiLocale(const MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 240,
          child: HeartsDisplay(hearts: 80, maxHearts: 99, size: 24),
        ),
      ),
    )));
    expect(find.text('80/99'), findsOneWidget);
    expect(find.byIcon(LucideIcons.heart), findsNWidgets(12));
    expect(tester.takeException(), isNull);
  });
}
