import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/screens/dashboard/today_tab.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> showJumpTo(
  WidgetTester tester, {
  required String language,
  double width = 360,
  double scale = 1,
  required List<String> navigated,
}) async {
  SharedPreferences.setMockInitialValues({'ui_locale_code': language});
  final prefs = await SharedPreferences.getInstance();
  final api = ApiClient(prefs);
  api.dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) => handler.reject(
      DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: 'Offline UI test'),
    ),
  ));
  final locale = LocaleProvider(api, prefs);
  await tester.runAsync(() => locale.init());
  await tester.binding.setSurfaceSize(Size(width, 760));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ChangeNotifierProvider<LocaleProvider>(
      create: (_) => locale,
      child: MaterialApp(
        locale: Locale(language),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 760),
            textScaler: TextScaler.linear(scale),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: TodayJumpToSection(
                pendingRequests: 3,
                onNavigate: navigated.add,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('compact Arabic discovery has eight distinct working destinations',
      (tester) async {
    final routes = <String>[];
    await showJumpTo(tester, language: 'ar', navigated: routes);
    expect(find.text('جرّب اليوم'), findsOneWidget);
    expect(find.text('أنشطة التعلم السريع'), findsOneWidget);
    expect(find.text('استمع وميّز'), findsOneWidget);
    expect(find.text('طابق الكلمات'), findsOneWidget);
    expect(find.text('الراديو'), findsOneWidget);
    expect(find.text('تحدّث الآن'), findsOneWidget);

    // A different destination is featured each day. Every route must remain
    // reachable exactly once, whether featured, in shortcuts, or in activities.
    const activities = [
      '/learn/hear-it',
      '/match-madness',
      '/radio',
      '/speaking',
      '/side-quests',
    ];
    const shortcuts = [
      '/practice/quests',
      '/practice/roleplay',
      '/learn/stories',
    ];
    const allRoutes = [...activities, ...shortcuts];
    final featuredTile = find.byKey(const ValueKey('home-featured-challenge'));
    expect(featuredTile, findsOneWidget);
    await tester.ensureVisible(featuredTile);
    await tester.tap(featuredTile);
    final featuredRoute = routes.single;
    expect(allRoutes, contains(featuredRoute));

    for (final route in allRoutes) {
      if (route == featuredRoute) {
        continue;
      }
      final tile = find.byKey(ValueKey(activities.contains(route)
          ? 'home-activity-$route'
          : 'home-shortcut-$route'));
      expect(tile, findsOneWidget);
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      expect(routes.last, route);
    }
    expect(routes.length, allRoutes.length);
    expect(routes.toSet(), allRoutes.toSet());
    expect(tester.takeException(), isNull);
  });

  testWidgets('English large type stays usable on narrow 320px screen',
      (tester) async {
    final routes = <String>[];
    await showJumpTo(
      tester,
      language: 'en',
      width: 320,
      scale: 1.55,
      navigated: routes,
    );
    expect(find.text('Quick activities'), findsOneWidget);
    expect(find.text('Hear It'), findsOneWidget);
    final speak = find.byKey(const ValueKey('home-activity-/speaking'));
    if (speak.evaluate().isNotEmpty) {
      await tester.ensureVisible(speak);
      await tester.tap(speak);
    } else {
      // On the day Speaking is featured it is intentionally absent below.
      final featured = find.byKey(const ValueKey('home-featured-challenge'));
      await tester.ensureVisible(featured);
      await tester.tap(featured);
    }
    expect(routes, ['/speaking']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic RTL at 320px and enlarged text has no overflow',
      (tester) async {
    final routes = <String>[];
    await showJumpTo(tester,
        language: 'ar', width: 320, scale: 1.6, navigated: routes);
    final challenge = find.byKey(const ValueKey('home-featured-challenge'));
    await tester.ensureVisible(challenge);
    await tester.tap(challenge);
    final featuredRoute = routes.single;
    final sideQuests = find.byKey(const ValueKey('home-activity-/side-quests'));
    if (featuredRoute == '/side-quests') {
      expect(sideQuests, findsNothing); // Avoid rendering a duplicate action.
    } else {
      expect(sideQuests, findsOneWidget);
      await tester.ensureVisible(sideQuests);
      await tester.tap(sideQuests);
      expect(routes, [featuredRoute, '/side-quests']);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact Arabic layout remains tappable at 280px width',
      (tester) async {
    final routes = <String>[];
    await showJumpTo(tester,
        language: 'ar', width: 280, scale: 1.25, navigated: routes);
    final hear = find.byKey(const ValueKey('home-activity-/learn/hear-it'));
    if (hear.evaluate().isNotEmpty) {
      await tester.ensureVisible(hear);
      await tester.tap(hear);
    } else {
      final featured = find.byKey(const ValueKey('home-featured-challenge'));
      await tester.ensureVisible(featured);
      await tester.tap(featured);
    }
    expect(routes, ['/learn/hear-it']);
    expect(tester.takeException(), isNull);
  });
}
