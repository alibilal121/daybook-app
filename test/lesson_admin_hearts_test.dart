import 'package:daybook_app/models/progress.dart';
import 'package:daybook_app/widgets/lesson/lesson_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Live admin heart maximum', () {
    test('progress parses 10-heart API configuration', () {
      final progress = LearningProgress.fromJson({
        'user_id': 42,
        'hearts': 5,
        'hearts_max': 10,
      });
      expect(progress.hearts, 5);
      expect(progress.heartsMax, 10);
    });

    test('camelCase aliases also parse without a default cap', () {
      final progress = LearningProgress.fromJson({
        'userId': 42,
        'hearts': 10,
        'maxHearts': 10,
      });
      expect(progress.heartsMax, 10);

      final unknown = LearningProgress.fromJson({
        'user_id': 42,
        'hearts': 5,
      });
      expect(unknown.heartsMax, isNull,
          reason: 'Missing admin data must not be shown as a five-heart cap');
    });

    Future<void> showHeader(
        WidgetTester tester, int hearts, int? maxHearts) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: LessonHeader(
            hearts: hearts,
            heartsMax: maxHearts,
            percentage: 37,
            onClose: () {},
          ),
        ),
      ));
    }

    testWidgets('five remaining with ten max renders 5 / 10', (tester) async {
      await showHeader(tester, 5, 10);
      expect(find.text('5 / 10'), findsOneWidget);
      expect(find.text('5 / 5'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ten remaining with ten max renders 10 / 10', (tester) async {
      await showHeader(tester, 10, 10);
      expect(find.text('10 / 10'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('unknown admin cap does not invent 5 / 5', (tester) async {
      await showHeader(tester, 5, null);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('5 / 5'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
