import 'package:daybook_app/theme/app_theme.dart';
import 'package:daybook_app/theme/theme.dart';
import 'package:daybook_app/widgets/common/duo_button.dart';
import 'package:daybook_app/widgets/daybook_ui/day_skeletons.dart';
import 'package:daybook_app/widgets/db/db.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer/shimmer.dart';

import 'helpers/ui_test_locale.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    Widget child, {
    Brightness brightness = Brightness.light,
    String language = 'en',
    Size size = const Size(320, 568),
    double scale = 1,
    bool reducedMotion = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(withUiLocale(
        MaterialApp(
          theme: buildDbTheme(brightness, langCode: language),
          home: Builder(
              builder: (context) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(scale),
                        disableAnimations: reducedMotion),
                    child: Directionality(
                      textDirection: language == 'ar'
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      child: Scaffold(body: child),
                    ),
                  )),
        ),
        code: language));
    await tester.pump(const Duration(milliseconds: 100));
  }

  final skeletons = <String, Widget>{
    'page': const DbPageShimmer(),
    'form': const DbFormShimmer(fields: 5),
    'grid': const DbGridShimmer(),
    'lesson': const DbLessonShimmer(),
    'book': const DbBookLessonsShimmer(),
    'contact': const DbContactInfoShimmer(),
    'today': const TodaySkeleton(),
    'profile': const ProfileSkeleton(),
    'user profile': const UserProfileSkeleton(),
    'notifications': const NotificationsSkeleton(),
    'courses': const CoursesSkeleton(),
    'school': const SchoolSkeleton(),
    'course detail': const CourseDetailSkeleton(),
  };
  for (final item in skeletons.entries) {
    for (final brightness in Brightness.values) {
      for (final size in [const Size(320, 568), const Size(568, 260)]) {
        testWidgets('${item.key} loading fits $brightness at $size in Arabic',
            (tester) async {
          await show(tester, item.value,
              brightness: brightness, language: 'ar', size: size, scale: 2);
          expect(tester.takeException(), isNull);
          expect(find.byType(Shimmer), findsOneWidget);
          final shimmer = tester.widget<Shimmer>(find.byType(Shimmer));
          expect(shimmer.direction, ShimmerDirection.rtl);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }

  testWidgets(
      'nested loading components share one animation and stop with reduced motion',
      (tester) async {
    const content = DayShimmer(
        child: Column(children: [
      DbInlineShimmer(),
      DayBone(height: 20),
      DbShimmer(child: DbSkeletonBox(height: 12)),
    ]));
    await show(tester, content);
    expect(find.byType(Shimmer), findsOneWidget);
    expect(tester.widget<Shimmer>(find.byType(Shimmer)).direction,
        ShimmerDirection.ltr);
    await show(tester, content, reducedMotion: true);
    expect(find.byType(Shimmer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inline loading honors the requested height', (tester) async {
    await show(
        tester, const Center(child: DbInlineShimmer(width: 75, height: 24)));
    expect(tester.getSize(find.byType(DbSkeletonBox)), const Size(75, 24));
  });

  for (final brightness in Brightness.values) {
    for (final language in ['en', 'ar']) {
      testWidgets('shared controls fit large $language labels in $brightness',
          (tester) async {
        final label = language == 'ar'
            ? 'حفظ الإعدادات والمتابعة إلى الدرس التالي'
            : 'Save settings and continue to the next lesson';
        await show(
            tester,
            SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final variant in DbButtonVariant.values) ...[
                        DbButton(
                            label: label,
                            onPressed: () {},
                            icon: Icons.check,
                            variant: variant,
                            expand: true),
                        const SizedBox(height: 8),
                      ],
                      for (final variant in DuoButtonVariant.values) ...[
                        DuoButton(
                            label: label,
                            onPressed: () {},
                            icon: Icons.check,
                            variant: variant,
                            fullWidth: true),
                        const SizedBox(height: 8),
                      ],
                    ])),
            brightness: brightness,
            language: language,
            scale: 2);
        expect(tester.takeException(), isNull);
        final theme = Theme.of(tester.element(find.byType(DbButton).first));
        final c =
            brightness == Brightness.dark ? DbColors.dark : DbColors.light;
        expect(theme.colorScheme.primary, c.primary);
        expect(
            AppPalette.of(tester.element(find.byType(DbButton).first)).primary,
            c.primary);
        final legacy = find.byWidgetPredicate(
            (w) => w is DuoButton && w.variant == DuoButtonVariant.primary);
        final decoration = tester
            .widget<AnimatedContainer>(find.descendant(
                of: legacy, matching: find.byType(AnimatedContainer)))
            .decoration! as BoxDecoration;
        expect(decoration.color, c.primary);
        expect(theme.textTheme.bodyMedium!.color!.computeLuminance() > .5,
            brightness == Brightness.dark);
      });
    }
  }

  testWidgets(
      'legacy primary buttons support keyboard activation and disabled state',
      (tester) async {
    var taps = 0;
    await show(tester,
        Center(child: DuoButton(label: 'Continue', onPressed: () => taps++)));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(taps, 1);
    await show(tester,
        const Center(child: DuoButton(label: 'Continue', onPressed: null)));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(taps, 1);
  });
}
