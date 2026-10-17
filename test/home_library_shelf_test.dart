import 'package:daybook_app/screens/dashboard/today_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _longArabic =
    'كتاب علم الأحياء للصف السادس الإعدادي العلمي - الفصل الأول والخلية والتراكيب الداخلية';

Future<void> pumpHomeBooks(
  WidgetTester tester, {
  double width = 390,
  bool rtl = false,
  double textScale = 1,
  VoidCallback? onFirstTap,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 750));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 750),
          textScaler: TextScaler.linear(textScale),
          disableAnimations: true,
        ),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            body: Builder(builder: (context) {
              return Center(
                child: SizedBox(
                  height: TodayLibraryBookTile.shelfHeightFor(context),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      TodayLibraryBookTile(
                        key: const ValueKey('first-book'),
                        book: {
                          'id': 1,
                          'title_en': 'An Introduction to Biology',
                          'title_ar': _longArabic,
                          'creator_name': 'Erydu Science',
                          'cover_url': 'https://example.invalid/book.png',
                        },
                        lang: rtl ? 'ar' : 'en',
                        onTap: onFirstTap ?? () {},
                      ),
                      const SizedBox(width: 14),
                      TodayLibraryBookTile(
                        key: const ValueKey('second-book'),
                        book: {
                          'id': 2,
                          'title_en':
                              'A second book with a very long title about history',
                          'title_ar': 'كتاب التاريخ والحضارة',
                        },
                        lang: rtl ? 'ar' : 'en',
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home book covers share a stable width and can be opened',
      (tester) async {
    var opens = 0;
    await pumpHomeBooks(tester, onFirstTap: () => opens++);
    expect(find.byType(TodayLibraryBookTile), findsNWidgets(2));
    expect(find.text('Erydu Science'), findsNothing);
    final cover = tester.widget<Image>(find.byType(Image).first);
    expect(cover.fit, BoxFit.contain); // show the complete, uncropped cover

    expect(tester.getSize(find.byKey(const ValueKey('first-book'))).width,
        TodayLibraryBookTile.tileWidth);
    expect(tester.getSize(find.byKey(const ValueKey('second-book'))).width,
        TodayLibraryBookTile.tileWidth);
    await tester.tap(find.text('An Introduction to Biology'));
    expect(opens, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small Arabic RTL viewport with enlarged text does not overflow',
      (tester) async {
    await pumpHomeBooks(tester, width: 320, rtl: true, textScale: 1.6);
    expect(find.text(_longArabic), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('first-book'))).width,
        TodayLibraryBookTile.tileWidth);
    expect(tester.takeException(), isNull);
  });
}
