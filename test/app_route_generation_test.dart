import 'package:daybook_app/app.dart';
import 'package:daybook_app/screens/auth/login_screen.dart';
import 'package:daybook_app/screens/dashboard/dashboard_screen.dart';
import 'package:daybook_app/screens/gamification/league_screen.dart';
import 'package:daybook_app/screens/learning/vocabulary_screen.dart';
import 'package:daybook_app/features/school/screens/lesson_screen.dart'
    as school;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<Widget> routeWidget(
    WidgetTester tester,
    RouteSettings settings,
  ) async {
    late Widget destination;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        final route = generateAppRoute(settings);
        expect(route, isA<MaterialPageRoute<dynamic>>());
        destination = (route! as MaterialPageRoute<dynamic>).builder(context);
        return const SizedBox.shrink();
      }),
    ));
    return destination;
  }

  testWidgets('dashboard and login route to the existing screen types',
      (tester) async {
    expect(
      await routeWidget(tester, const RouteSettings(name: '/dashboard')),
      isA<DashboardScreen>(),
    );
    expect(
      await routeWidget(tester, const RouteSettings(name: '/login')),
      isA<LoginScreen>(),
    );
  });

  testWidgets('legacy aliases preserve destinations', (tester) async {
    expect(
      await routeWidget(
          tester, const RouteSettings(name: '/gamification/leaderboard')),
      isA<LeagueScreen>(),
    );
    expect(
      await routeWidget(tester, const RouteSettings(name: '/learn/vocabulary')),
      isA<VocabularyScreen>(),
    );
  });

  testWidgets('lesson URLs preserve the lesson identifier', (tester) async {
    final destination = await routeWidget(
        tester, const RouteSettings(name: '/school/lessons/lesson-g12-1-01'));
    expect(destination, isA<school.LessonScreen>());
    expect((destination as school.LessonScreen).lessonId, 'lesson-g12-1-01');
  });

  testWidgets('unknown links still show fallback Material route',
      (tester) async {
    final result = await routeWidget(
        tester, const RouteSettings(name: '/unrecognized/deep-link'));
    expect(result.runtimeType.toString(), contains('RouteNotFound'));
  });
}
