import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/widgets/lesson/out_of_hearts_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The screen reads strings from LocaleProvider, so tests must provide one.
Future<void> pumpWithLocale(WidgetTester tester, Widget child) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final api = ApiClient(prefs);
  await tester.pumpWidget(MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      ChangeNotifierProvider(create: (_) => LocaleProvider(api, prefs)),
    ],
    child: MaterialApp(home: child),
  ));
}

void main() {
  group('OutOfHeartsScreen', () {
    testWidgets('renders heartsMax=10 without crash', (tester) async {
      await pumpWithLocale(tester, OutOfHeartsScreen(
        correctCount: 8,
        heartsMax: 10,
        refillCostXp: 0,
        refillMinutes: 15,
        refillAmount: 1,
        nextRefillAt: null,
        onRefill: () async {},
        onQuit: () {},
      ));
      expect(tester.takeException(), isNull);
    });
    testWidgets('renders with paid refill cost=50', (tester) async {
      await pumpWithLocale(tester, OutOfHeartsScreen(
        correctCount: 0,
        heartsMax: 5,
        refillCostXp: 50,
        refillMinutes: 30,
        refillAmount: 1,
        nextRefillAt: null,
        onRefill: () async {},
        onQuit: () {},
      ));
      expect(tester.takeException(), isNull);
    });
    testWidgets('renders timer-only cost=0', (tester) async {
      await pumpWithLocale(tester, OutOfHeartsScreen(
        correctCount: 0,
        heartsMax: 5,
        refillCostXp: 0,
        refillMinutes: 30,
        refillAmount: 1,
        nextRefillAt: null,
        onRefill: () async {},
        onQuit: () {},
      ));
      expect(tester.takeException(), isNull);
    });
  });
}
