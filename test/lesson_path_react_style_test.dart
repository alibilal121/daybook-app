import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/models/lesson.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/widgets/learning/lesson_path.dart';
import 'package:daybook_app/widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<Lesson> sampleLessons() => List.generate(
      4,
      (i) => Lesson(
        id: 'lesson-$i',
        unitId: 'unit-a',
        title: ['Jobs', 'What Is Your Job?', 'At School', 'University'][i],
        description: '',
        orderNumber: i,
        type: 'regular',
        xpReward: 10,
        estimatedTime: 4,
      ),
    );

Future<void> pumpReactPath(
  WidgetTester tester, {
  required Set<String> completed,
  required void Function(Lesson) onTap,
  bool locked = false,
  bool rtl = false,
  double width = 390,
  double textScale = 1,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 780));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final api = ApiClient(prefs);
  await tester.pumpWidget(ChangeNotifierProvider(
    create: (_) => LocaleProvider(api, prefs),
    child: MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 780),
          textScaler: TextScaler.linear(textScale),
          disableAnimations: true,
        ),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            body: SingleChildScrollView(
              child: CourseUnitSection(
                unitIndex: 1,
                unitTitle: 'Work and School',
                lessons: sampleLessons(),
                isCompleted: (id) => completed.contains(id),
                locked: locked,
                onLessonTap: onTap,
              ),
            ),
          ),
        ),
      ),
    ),
  ));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

void main() {
  testWidgets('web-style flat nodes show completed, current and locked',
      (tester) async {
    final tapped = <String>[];
    await pumpReactPath(
      tester,
      completed: {'lesson-0', 'lesson-1'},
      onTap: (lesson) => tapped.add(lesson.id),
    );
    final nodes = tester
        .widgetList<CourseLessonPathNode>(find.byType(CourseLessonPathNode))
        .toList();
    expect(nodes, hasLength(4));
    expect(nodes[0].completed, isTrue);
    expect(nodes[1].completed, isTrue);
    expect(nodes[2].isCurrent, isTrue);
    expect(nodes[3].isCurrent, isFalse);
    // The unit path must NOT use the emoji-based 3D art or connector painter.
    expect(find.byType(EryduArt), findsNothing);
    expect(find.byType(EryduSymbol), findsNothing);
    await tester.ensureVisible(find.byType(CourseLessonPathNode).at(2));
    await tester.tap(find
        .descendant(
          of: find.byType(CourseLessonPathNode).at(2),
          matching: find.byType(InkWell),
        )
        .first);
    expect(tapped, ['lesson-2']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('locked lesson and locked unit cannot open', (tester) async {
    var taps = 0;
    await pumpReactPath(tester,
        completed: {}, locked: true, onTap: (_) => taps++);
    final nodes = tester
        .widgetList<CourseLessonPathNode>(find.byType(CourseLessonPathNode))
        .toList();
    expect(nodes.every((n) => !n.isCurrent), isTrue);
    await tester.ensureVisible(find.byType(CourseLessonPathNode).first);
    await tester.tap(find.byType(CourseLessonPathNode).first,
        warnIfMissed: false);
    expect(taps, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('completed unit does not incorrectly show a START lesson',
      (tester) async {
    await pumpReactPath(tester,
        completed: {'lesson-0', 'lesson-1', 'lesson-2', 'lesson-3'},
        onTap: (_) {});
    final nodes = tester
        .widgetList<CourseLessonPathNode>(find.byType(CourseLessonPathNode))
        .toList();
    expect(nodes.every((n) => n.completed && !n.isCurrent), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small RTL screens with large text do not overflow',
      (tester) async {
    await pumpReactPath(tester,
        width: 320,
        rtl: true,
        textScale: 1.4,
        completed: {'lesson-0'},
        onTap: (_) {});
    expect(find.byType(CourseLessonPathNode), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  test('offsets match web LessonNode pattern exactly', () {
    expect(CourseLessonPathNode.offsets, [0, 40, 0, -40]);
  });
}
