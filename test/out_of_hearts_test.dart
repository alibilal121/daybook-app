import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/widgets/lesson/out_of_hearts_screen.dart';

void main() {
  group('OutOfHeartsScreen', () {
    testWidgets('renders heartsMax=10 without crash', (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: OutOfHeartsScreen(
        correctCount: 8,
        heartsMax: 10,
        refillCostXp: 0,
        refillMinutes: 15,
        refillAmount: 1,
        nextRefillAt: null,
        onRefill: () async {},
        onQuit: () {},
      )));
      expect(tester.takeException(), isNull);
    });
    testWidgets('renders with paid refill cost=50', (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: OutOfHeartsScreen(
        correctCount: 0,
        heartsMax: 5,
        refillCostXp: 50,
        refillMinutes: 30,
        refillAmount: 1,
        nextRefillAt: null,
        onRefill: () async {},
        onQuit: () {},
      )));
      expect(tester.takeException(), isNull);
    });
    testWidgets('renders timer-only cost=0', (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: OutOfHeartsScreen(
        correctCount: 0,
        heartsMax: 5,
        refillCostXp: 0,
        refillMinutes: 30,
        refillAmount: 1,
        nextRefillAt: null,
        onRefill: () async {},
        onQuit: () {},
      )));
      expect(tester.takeException(), isNull);
    });
  });
}
