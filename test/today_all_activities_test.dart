import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/screens/dashboard/today_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('all five activities always exist and each opens its route',
      (tester) async {
    SharedPreferences.setMockInitialValues({'ui_locale_code': 'ar'});
    final prefs = await SharedPreferences.getInstance();
    final api = ApiClient(prefs);
    final selectedRoutes = <String>[];
    await tester.binding.setSurfaceSize(const Size(320, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LocaleProvider(api, prefs),
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: TodayPracticeActivities(onNavigate: selectedRoutes.add),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final allRoutes = TodayPracticeActivities.routes;
    expect(allRoutes, [
      '/learn/hear-it',
      '/match-madness',
      '/radio',
      '/speaking',
      '/side-quests',
    ]);
    for (final route in allRoutes) {
      final finder = find.byKey(ValueKey('home-activity-$route'));
      expect(finder, findsOneWidget);
      await tester.ensureVisible(finder);
      await tester.tap(finder);
    }
    expect(selectedRoutes, allRoutes);
    expect(tester.takeException(), isNull);
  });
}
