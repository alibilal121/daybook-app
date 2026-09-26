import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/lesson/lesson_header.dart';

void main() {
  group('LessonHeader hearts display', () {
    testWidgets('shows "8 / 10" when heartsMax is 10', (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: LessonHeader(
        hearts: 8,
        heartsMax: 10,
        percentage: 40,
        onClose: () {},
      ))));
      expect(find.text('8 / 10'), findsOneWidget);
    });
    testWidgets('shows "5" alone when heartsMax is null', (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: LessonHeader(
        hearts: 5,
        percentage: 40,
        onClose: () {},
      ))));
      expect(find.text('5'), findsOneWidget);
      expect(find.text('5 / 5'), findsNothing);
    });
    testWidgets('respects admin max=15', (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: LessonHeader(
        hearts: 12,
        heartsMax: 15,
        percentage: 10,
        onClose: () {},
      ))));
      expect(find.text('12 / 15'), findsOneWidget);
    });
    testWidgets('close button fires callback', (tester) async {
      var tapped = false;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: LessonHeader(
        hearts: 5,
        heartsMax: 10,
        percentage: 0,
        onClose: () => tapped = true,
      ))));
      await tester.tap(find.byIcon(LucideIcons.x));
      expect(tapped, isTrue);
    });
  });
}
