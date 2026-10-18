import 'helpers/ui_test_locale.dart';
import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/features/adventure/world/broomrider/br_variants.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/screens/dashboard/today_tab.dart';
import 'package:daybook_app/screens/marketplace/marketplace_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ApiClient> _testApi() async {
  SharedPreferences.setMockInitialValues({'ui_locale_code': 'ar'});
  final prefs = await SharedPreferences.getInstance();
  return ApiClient(prefs);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('featured books use the live marketplace route and list response',
      () async {
    final api = await _testApi();
    final called = <String>[];
    api.dio.interceptors.add(
      InterceptorsWrapper(onRequest: (options, handler) {
        called.add('${options.method} ${options.path}');
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: [
            {'id': 11, 'title_ar': 'كتاب الأحياء', 'title_en': 'Biology'},
            {'id': 12, 'title_ar': 'الرياضيات', 'title_en': 'Math'}
          ],
        ));
      }),
    );
    final books = await MarketplaceApi(api).featuredBooks(limit: 5);
    expect(books.map((b) => b['id']), [11, 12]);
    expect(called, ['GET /marketplace/books/featured?limit=5']);
  });

  testWidgets('Adventure uses the real character and opens on tap',
      (tester) async {
    SharedPreferences.setMockInitialValues({'ui_locale_code': 'ar'});
    final prefs = await SharedPreferences.getInstance();
    final api = ApiClient(prefs);
    var opens = 0;
    await tester.pumpWidget(
      withUiLocale(ChangeNotifierProvider(
        create: (_) => LocaleProvider(api, prefs),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                height: 290,
                child: AdventureExploreTile(
                  passed: 2,
                  total: 6,
                  rider: seeker,
                  onTap: () => opens++,
                ),
              ),
            ),
          ),
        ),
      )),
    );
    await tester.pump();
    expect(find.byType(AdventureExploreCharacter), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(AdventureExploreTile));
    expect(opens, 1);
  });

  testWidgets('marketplace recommendation shows stars, lessons and price',
      (tester) async {
    SharedPreferences.setMockInitialValues({'ui_locale_code': 'ar'});
    final prefs = await SharedPreferences.getInstance();
    final api = ApiClient(prefs);
    var opens = 0;
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      withUiLocale(ChangeNotifierProvider(
        create: (_) => LocaleProvider(api, prefs),
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 740),
              textScaler: TextScaler.linear(1.4),
              disableAnimations: true,
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: TodayMarketplaceBookTile(
                    book: {
                      'id': 18,
                      'title_ar': 'كتاب علم الأحياء المتقدم',
                      'title_en': 'Advanced Biology',
                      'is_featured': 1,
                      'rating_avg': '4.6',
                      'rating_count': 21,
                      'total_lessons': 12,
                      'price': 0,
                    },
                    lang: 'ar',
                    onTap: () => opens++,
                  ),
                ),
              ),
            ),
          ),
        ),
      )),
    );
    await tester.pump();
    expect(find.text('مميز'), findsOneWidget);
    expect(find.text('4.6 (21)'), findsOneWidget);
    expect(find.text('12 درس'), findsOneWidget);
    expect(find.text('مجاني'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNothing); // flat Lucide, not Material
    await tester.tap(find.byType(TodayMarketplaceBookTile));
    expect(opens, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unrated marketplace books do not show fabricated ratings',
      (tester) async {
    await tester.pumpWidget(withUiLocale(MaterialApp(
      home: Scaffold(
        body: TodayMarketplaceBookTile(
          book: {
            'id': 21,
            'title_en': 'A new science book',
            'rating_avg': 0,
            'rating_count': 0,
            'total_lessons': 5,
            'price': '8000',
            'currency': 'IQD',
          },
          lang: 'en',
          onTap: () {},
        ),
      ),
    )));
    expect(find.text('New'), findsOneWidget);
    expect(find.text('8,000'), findsNothing);
    expect(find.text('8000 IQD'), findsOneWidget);
    expect(find.text('5 lessons'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
