import 'dart:io';
import 'dart:ui' as ui;
import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/i18n/app_strings.dart';
import 'package:daybook_app/models/lesson.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/widgets/learning/lesson_path.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PreviewLocale extends LocaleProvider {
  _PreviewLocale(super.api, super.prefs);

  @override
  AppStrings get strings => AppStrings(
        strings: const {
          'course.unitLabel': 'UNIT',
          'auto.start': 'START',
          'game.xp': 'XP',
        },
        langCode: 'en',
        isRtl: false,
      );
}

void main() {
  testWidgets('render Flutter path matching the React web LessonNode',
      (tester) async {
    const width = 390.0;
    const height = 1600.0;
    final fonts = FontLoader('Rubik')
      ..addFont(
          rootBundle.load('assets/fonts/Rubik/Rubik-VariableFont_wght.ttf'));
    final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
      ..addFont(
          rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'));
    await fonts.load();
    await lucide.load();
    await tester.binding.setSurfaceSize(const Size(width, height));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final locale = _PreviewLocale(ApiClient(prefs), prefs);
    final renderKey = GlobalKey();
    final labels = [
      'Jobs',
      'What Is Your Job?',
      'At School',
      'University',
      'School Subjects',
      'My School Life',
    ];
    final items = [
      for (var i = 0; i < labels.length; i++)
        Lesson(
            id: 'sample-$i',
            unitId: 'sample',
            title: labels[i],
            description: '',
            orderNumber: i,
            type: 'regular',
            xpReward: 10,
            estimatedTime: 5),
    ];
    await tester.pumpWidget(ChangeNotifierProvider<LocaleProvider>.value(
      value: locale,
      child: MaterialApp(
        theme: ThemeData(
          scaffoldBackgroundColor: const Color(0xFFF5F7F5),
          fontFamily: 'Rubik',
        ),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(width, height),
            disableAnimations: true,
          ),
          child: RepaintBoundary(
            key: renderKey,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: CourseUnitSection(
                      unitTitle: 'Work and School',
                      unitIndex: 1,
                      lessons: items,
                      isCompleted: (id) => id == 'sample-0' || id == 'sample-1',
                      onLessonTap: (_) {},
                    )),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    // Flutter's test rasterizer decodes bundled WebP sprites asynchronously.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pump();
    expect(tester.takeException(), isNull);
    final boundary =
        renderKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final dest =
        File('docs/visual/icon-system/lesson_path_react_match_preview.png');
    final byteCount = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = data!.buffer.asUint8List();
      await dest.writeAsBytes(bytes);
      image.dispose();
      return bytes.length;
    });
    expect(byteCount, greaterThan(1000));
  });
}
