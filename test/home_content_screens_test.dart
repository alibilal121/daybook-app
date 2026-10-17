import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/models/course.dart';
import 'package:daybook_app/providers/content_provider.dart';
import 'package:daybook_app/providers/learning_provider.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/screens/learning/stories_screen.dart';
import 'package:daybook_app/screens/practice/roleplay_list_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SelectedLearningCourse extends ChangeNotifier
    implements LearningProvider {
  final _courses = <Course>[
    Course(
      id: 'chinese-basics',
      language: 'Chinese',
      name: 'Chinese Basics',
      description: '',
      icon: 'book',
      level: 'Beginner',
    ),
  ];
  @override
  List<Course> get courses => _courses;
  @override
  String? get learningLang => 'Chinese';
  @override
  String? get learningCourseId => 'chinese-basics';
  @override
  Future<void> loadCourses({bool force = false}) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> pumpContentScreen(
  WidgetTester tester, {
  required Widget screen,
  required String targetRoute,
  required ValueChanged<Object?> onDestination,
  required List<String> requests,
  String cachedCourseId = 'chinese-basics',
  bool noRoleplayScenarios = false,
}) async {
  SharedPreferences.setMockInitialValues({
    'ui_locale_code': 'ar',
    'learning_lang': 'Chinese',
    'learning_course_id': cachedCourseId,
  });
  final prefs = await SharedPreferences.getInstance();
  final api = ApiClient(prefs);
  final learning = SelectedLearningCourse();
  api.dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
    requests.add('${options.method} ${options.path}');
    Object data;
    if (options.path == '/learning/stories') {
      expect(options.queryParameters['courseId'], 'chinese-basics');
      data = [
        {
          'id': 'chinese-story-1',
          'course_id': 'chinese-basics',
          'title': 'The Tea Shop',
          'title_ar': 'متجر الشاي',
          'difficulty': 1,
          'available': true,
          'xp_reward': 30,
        }
      ];
    } else if (options.path == '/learning/roleplay/scenarios') {
      expect(options.queryParameters['course_id'], 'chinese-basics');
      expect(options.headers['x-learning-course'], 'chinese-basics');
      expect(options.headers['x-lang'], 'ar');
      data = noRoleplayScenarios
          ? []
          : [
              {
                'id': 'chinese-cafe-1',
                'title': 'At the café',
                'title_ar': 'في المقهى',
                'description': 'Order a drink',
                'description_ar': 'اطلب مشروبًا',
                'difficulty': 1,
              }
            ];
    } else {
      return handler.reject(DioException(
        requestOptions: options,
        message: 'Unexpected endpoint: ${options.path}',
      ));
    }
    handler.resolve(Response(
      requestOptions: options,
      statusCode: 200,
      data: data,
    ));
  }));
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider<LearningProvider>.value(value: learning),
        ChangeNotifierProvider<ContentProvider>(
          create: (_) => ContentProvider(api),
        ),
        ChangeNotifierProvider<LocaleProvider>(
          create: (_) => LocaleProvider(api, prefs),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: screen,
        onGenerateRoute: (settings) {
          if (settings.name == targetRoute) {
            onDestination(settings.arguments);
            return MaterialPageRoute<void>(
              builder: (_) => const Scaffold(
                body: Center(child: Text('DESTINATION_OPENED')),
              ),
            );
          }
          return null;
        },
      ),
    ),
  );
  await tester.pump();
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Stories shows published Chinese story from saved course',
      (tester) async {
    final requests = <String>[];
    Object? opened;
    await pumpContentScreen(
      tester,
      screen: const StoriesScreen(),
      targetRoute: '/story',
      requests: requests,
      onDestination: (v) => opened = v,
    );
    expect(find.text('متجر الشاي'), findsOneWidget);
    await tester.tap(find.text('متجر الشاي'));
    await tester.pumpAndSettle();
    expect(find.text('DESTINATION_OPENED'), findsOneWidget);
    expect((opened as Map)['storyId'], 'chinese-story-1');
    expect(requests, ['GET /learning/stories']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Roleplay overrides an outdated cached course header without changing UI language',
      (tester) async {
    final requests = <String>[];
    await pumpContentScreen(
      tester,
      screen: const RoleplayListScreen(),
      targetRoute: '/practice/roleplay/chat',
      requests: requests,
      cachedCourseId: 'english-basics',
      onDestination: (_) {},
    );
    expect(find.text('في المقهى'), findsOneWidget);
    expect(find.text('Choose language'), findsNothing);
    expect(find.text('اختيار لغة'), findsNothing);
    expect(requests, ['GET /learning/roleplay/scenarios']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Empty Roleplay does not display an extra language picker',
      (tester) async {
    final requests = <String>[];
    await pumpContentScreen(
      tester,
      screen: const RoleplayListScreen(),
      targetRoute: '/practice/roleplay/chat',
      requests: requests,
      noRoleplayScenarios: true,
      onDestination: (_) {},
    );
    expect(find.text('لم تُنشر محادثات تمثيل الأدوار لهذه الدورة بعد.'),
        findsOneWidget);
    expect(find.text('اختيار لغة'), findsNothing);
    expect(find.text('افتح التعلّم'), findsNothing);
    expect(find.text('Choose language'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Roleplay shows course scenarios and navigates to chat',
      (tester) async {
    final requests = <String>[];
    Object? opened;
    await pumpContentScreen(
      tester,
      screen: const RoleplayListScreen(),
      targetRoute: '/practice/roleplay/chat',
      requests: requests,
      onDestination: (v) => opened = v,
    );
    expect(find.text('في المقهى'), findsOneWidget);
    await tester.tap(find.text('في المقهى'));
    await tester.pumpAndSettle();
    expect(find.text('DESTINATION_OPENED'), findsOneWidget);
    expect((opened as Map)['scenarioId'], 'chinese-cafe-1');
    expect(requests, ['GET /learning/roleplay/scenarios']);
    expect(tester.takeException(), isNull);
  });
}
