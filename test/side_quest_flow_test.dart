import 'helpers/ui_test_locale.dart';
import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/models/side_quest.dart';
import 'package:daybook_app/providers/side_quest_provider.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/screens/learning/side_quest_list_screen.dart';
import 'package:daybook_app/widgets/brand/erydu_icons.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _sample = <String, dynamic>{
  'id': 'quest-1',
  'title': 'Greetings Sprint',
  'title_ar': 'سباق التحيات',
  'description': 'Race the clock! 5 greeting questions in 90 seconds.',
  'description_ar': 'أجب عن خمس أسئلة خلال تسعين ثانية',
  'icon': '⚡',
  'timeLimitSeconds': 90,
  'exerciseCount': 5,
  'xpReward': 40,
  'completed': false,
  'attempts': 0,
  'bestScore': 0,
};

Future<(ApiClient, List<String>)> mockQuestApi() async {
  SharedPreferences.setMockInitialValues({'ui_locale_code': 'ar'});
  final prefs = await SharedPreferences.getInstance();
  final api = ApiClient(prefs);
  final routes = <String>[];
  api.dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
    routes.add('${options.method} ${options.path}');
    Object data;
    if (options.method == 'GET' && options.path == '/side-quests') {
      data = [_sample];
    } else if (options.method == 'POST' &&
        options.path == '/side-quests/quest-1/start') {
      data = {
        'quest': _sample,
        'exercises': [
          {
            'id': 'exercise-1',
            'type': 'multiple-choice',
            'question': 'Hello?',
            'options': ['Hi', 'Goodbye'],
            'correctAnswer': 'Hi'
          }
        ],
      };
    } else if (options.method == 'POST' &&
        options.path == '/side-quests/quest-1/submit') {
      data = {'score': 100, 'xpEarned': 40, 'completed': true};
    } else {
      return handler.reject(DioException(
        requestOptions: options,
        message: 'Unexpected endpoint ${options.path}',
      ));
    }
    handler.resolve(
        Response(requestOptions: options, statusCode: 200, data: data));
  }));
  return (api, routes);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('quest list/start/submit use the canonical working endpoints', () async {
    final (api, routes) = await mockQuestApi();
    final provider = SideQuestProvider(api);
    await provider.loadQuests(force: true);
    expect(provider.quests.single.localizedTitle('ar'), 'سباق التحيات');

    final session = await provider.startQuest('quest-1');
    expect(session, isNotNull);
    expect(session!.exercises.single.correctAnswer, 'Hi');

    final result = await provider.submitQuest(
      questId: 'quest-1',
      correctCount: 1,
      totalCount: 1,
      timeLeftMs: 45000,
    );
    expect(result?.xpEarned, 40);
    expect(routes, [
      'GET /side-quests',
      'POST /side-quests/quest-1/start',
      'POST /side-quests/quest-1/submit',
      'GET /side-quests',
    ]);
  });

  testWidgets('tapping a quest in the list opens the selected quest route',
      (tester) async {
    final (api, routes) = await mockQuestApi();
    SharedPreferences.setMockInitialValues({'ui_locale_code': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final provider = SideQuestProvider(api);
    await tester.runAsync(() => provider.loadQuests(force: true));
    await tester.pumpWidget(withUiLocale(MultiProvider(
      providers: [
        ChangeNotifierProvider<SideQuestProvider>.value(value: provider),
        ChangeNotifierProvider<LocaleProvider>(
          create: (_) => LocaleProvider(api, prefs),
        ),
      ],
      child: MaterialApp(
        onGenerateRoute: (settings) {
          if (settings.name == '/side-quest') {
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: Center(child: Text('Opened ${args['questId']}')),
              ),
            );
          }
          return null;
        },
        home: const SideQuestListScreen(),
      ),
    )));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SideQuestCard), findsOneWidget);
    await tester.tap(find
        .descendant(
            of: find.byType(SideQuestCard), matching: find.byType(InkWell))
        .first);
    await tester.pumpAndSettle();
    expect(find.text('Opened quest-1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(routes.where((r) => r == 'GET /side-quests'), isNotEmpty);
  });

  testWidgets('compact card is fully tappable with flat icon', (tester) async {
    var taps = 0;
    await tester.pumpWidget(withUiLocale(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SideQuestCard(
            quest: SideQuest.fromJson(_sample),
            lang: 'en',
            onTap: () => taps++,
          ),
        ),
      ),
    )));
    expect(find.byType(EryduBadgeIcon), findsOneWidget);
    expect(find.text('Greetings Sprint'), findsOneWidget);
    await tester.tap(find.text('Greetings Sprint'));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small RTL card with large text does not overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(withUiLocale(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 700),
          textScaler: TextScaler.linear(1.5),
          disableAnimations: true,
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SideQuestCard(
                quest: SideQuest.fromJson(_sample),
                lang: 'ar',
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    )));
    expect(find.text('سباق التحيات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
