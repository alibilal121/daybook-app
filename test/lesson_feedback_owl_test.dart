import 'dart:io';
import 'dart:ui' as ui;

import 'package:daybook_app/core/api/api_client.dart';
import 'package:daybook_app/core/i18n/app_strings.dart';
import 'package:daybook_app/providers/locale_provider.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/lesson/erydu_feedback_owl.dart';
import 'package:daybook_app/widgets/lesson/question_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestLocaleProvider extends LocaleProvider {
  _TestLocaleProvider(ApiClient api, SharedPreferences prefs)
      : super(api, prefs);

  @override
  AppStrings get strings => AppStrings(
        strings: const {
          'auto.nicely_done': 'Nicely done!',
          'auto.not_quite_try_again': 'Not quite. Try again.',
        },
        langCode: 'en',
        isRtl: false,
      );
}

Future<void> _pumpWithLocale(
  WidgetTester tester,
  Widget child, {
  bool reducedMotion = false,
  bool dark = false,
  bool rtl = false,
  double textScale = 1,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final locale = _TestLocaleProvider(ApiClient(prefs), prefs);
  await tester.pumpWidget(ChangeNotifierProvider<LocaleProvider>(
    create: (_) => locale,
    child: MaterialApp(
      theme: ThemeData(
        brightness: dark ? Brightness.dark : Brightness.light,
        fontFamily: 'Rubik',
      ),
      home: MediaQuery(
        data: MediaQueryData(
          disableAnimations: reducedMotion,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(body: Center(child: child)),
        ),
      ),
    ),
  ));
}

void main() {
  testWidgets('lesson feedback follows answer status and resets for retries', (
    tester,
  ) async {
    final status = ValueNotifier<bool?>(null);
    addTearDown(status.dispose);
    await _pumpWithLocale(
        tester,
        SizedBox(
          width: 320,
          child: ValueListenableBuilder<bool?>(
            valueListenable: status,
            builder: (context, value, child) => QuestionBubble(
              question: 'Is this statement true or false?',
              status: value,
            ),
          ),
        ));
    expect(find.byType(EryduFeedbackOwl), findsOneWidget);
    expect(
        tester
            .widget<EryduFeedbackOwl>(find.byType(EryduFeedbackOwl))
            .isCorrect,
        isNull);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(FutureBuilder), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);

    for (final result in [true, false, true]) {
      status.value = result;
      await tester.pump();
      expect(
          tester
              .widget<EryduFeedbackOwl>(find.byType(EryduFeedbackOwl))
              .isCorrect,
          result);
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      status.value = null;
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    }
  });

  testWidgets('narrow question bubbles support dark mode, RTL, and large text',
      (
    tester,
  ) async {
    for (final dark in [false, true]) {
      for (final status in <bool?>[null, true, false]) {
        await _pumpWithLocale(
            tester,
            SizedBox(
              width: 280,
              child: QuestionBubble(
                question: 'هل هذه العبارة صحيحة أم خاطئة؟',
                status: status,
              ),
            ),
            dark: dark,
            rtl: true,
            textScale: 2);
        await tester.pumpAndSettle();
        final owl =
            tester.widget<EryduFeedbackOwl>(find.byType(EryduFeedbackOwl));
        expect(owl.correctColor,
            dark ? DbColors.dark.success : DbColors.light.success);
        expect(owl.incorrectColor,
            dark ? DbColors.dark.danger : DbColors.light.danger);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets(
      'reduced motion keeps lesson feedback static and announces result', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      for (final status in [true, false]) {
        await _pumpWithLocale(
            tester,
            SizedBox(
              width: 320,
              child: QuestionBubble(question: 'True or false?', status: status),
            ),
            reducedMotion: true);
        await tester.pump();
        expect(tester.hasRunningAnimations, isFalse);
        expect(
            find.bySemanticsLabel(
                status ? 'Nicely done!' : 'Not quite. Try again.'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    } finally {
      semantics.dispose();
    }
  });

  // Optional visual export: the normal test suite does not write preview files.
  final previewPath = Platform.environment['OWL_PREVIEW_PATH'];
  if (previewPath != null) {
    testWidgets('exports the actual lesson question bubble preview',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1140, 310));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() async {
        final font = FontLoader('Rubik');
        font.addFont(
            rootBundle.load('assets/fonts/Rubik/Rubik-VariableFont_wght.ttf'));
        await font.load();
      });
      final boundaryKey = GlobalKey();
      await _pumpWithLocale(
          tester,
          RepaintBoundary(
            key: boundaryKey,
            child: ColoredBox(
              color: DbColors.light.bg,
              child: SizedBox(
                width: 1140,
                height: 310,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final result in <bool?>[null, true, false])
                      SizedBox(
                          width: 340,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                  result == null
                                      ? 'BEFORE ANSWERING'
                                      : (result ? 'CORRECT' : 'NOT CORRECT'),
                                  style: DbType.title
                                      .copyWith(color: DbColors.light.text)),
                              const SizedBox(height: 24),
                              QuestionBubble(
                                  question: 'The Earth orbits the Sun.',
                                  status: result),
                            ],
                          )),
                  ],
                ),
              ),
            ),
          ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final boundary = boundaryKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final rendered = await boundary.toImage(pixelRatio: 2);
        final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
        await File(previewPath).writeAsBytes(bytes!.buffer.asUint8List());
        rendered.dispose();
      });
    });
  }
}
