import 'helpers/ui_test_locale.dart';
import 'package:daybook_app/screens/profile/profile_progress_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> openProgress(
  WidgetTester tester, {
  double width = 390,
  String language = 'en',
  double textScale = 1,
  ThemeMode theme = ThemeMode.light,
  ValueChanged<String>? onNavigate,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 750));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    withUiLocale(MaterialApp(
      locale: Locale(language),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeMode: theme,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 750),
          textScaler: TextScaler.linear(textScale),
          disableAnimations: true,
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ProfileProgressSection(
              achievementsUnlocked: 4,
              onNavigate: onNavigate ?? (_) {},
            ),
          ),
        ),
      ),
    )),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('matches React row order, achievement count, and five routes',
      (tester) async {
    final routes = <String>[];
    await openProgress(tester, onNavigate: routes.add);
    final titles = [
      'Achievements',
      'Leaderboard',
      'Shop',
      'My recordings',
      'Friends',
    ];
    final expectedRoutes = [
      '/learn/achievements',
      '/gamification/leaderboard',
      '/gamification/shop',
      '/speaking/review',
      '/social/friends',
    ];
    expect(find.text('Achievements unlocked: 4'), findsOneWidget);
    expect(find.text('See your league ranking'), findsOneWidget);
    expect(find.text('Past speaking submissions'), findsOneWidget);
    for (final title in titles) {
      expect(find.text(title), findsOneWidget);
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
    }
    expect(routes, expectedRoutes);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic RTL and large text have no overflow', (tester) async {
    final routes = <String>[];
    await openProgress(
      tester,
      width: 320,
      language: 'ar',
      textScale: 1.6,
      onNavigate: routes.add,
    );
    expect(find.text('الإنجازات'), findsOneWidget);
    expect(find.text('لوحة المتصدرين'), findsOneWidget);
    expect(find.text('آخر النشاطات'), findsNothing);
    await tester.ensureVisible(find.text('الأصدقاء'));
    await tester.tap(find.text('الأصدقاء'));
    expect(routes, ['/social/friends']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark mode still shows accessible destinations', (tester) async {
    await openProgress(tester, theme: ThemeMode.dark);
    expect(find.text('Achievements'), findsOneWidget);
    expect(find.text('Activity feed'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
