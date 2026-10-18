import 'dart:io';
import 'package:daybook_app/features/school/models/school_models.dart';
import 'package:daybook_app/features/school/widgets/lesson_layout/lesson_layout_view.dart';
import 'package:daybook_app/widgets/db/db.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// Test the existing WebView platform contract, without adding another plugin.
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import 'helpers/ui_test_locale.dart';

class LessonTestPlatform extends WebViewPlatform {
  late LessonTestController controller;
  bool finish = true;
  @override
  PlatformWebViewController createPlatformWebViewController(
          PlatformWebViewControllerCreationParams params) =>
      controller = LessonTestController(params, finish: finish);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
          PlatformNavigationDelegateCreationParams params) =>
      LessonTestDelegate(params);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
          PlatformWebViewWidgetCreationParams params) =>
      LessonTestWidget(params);
}

class LessonTestDelegate extends PlatformNavigationDelegate {
  LessonTestDelegate(super.params) : super.implementation();
  NavigationRequestCallback? navigate;
  PageEventCallback? finished;
  @override
  Future<void> setOnNavigationRequest(
      NavigationRequestCallback callback) async {
    navigate = callback;
  }

  @override
  Future<void> setOnPageFinished(PageEventCallback callback) async {
    finished = callback;
  }

  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback callback) async {}
}

class LessonTestController extends PlatformWebViewController {
  LessonTestController(super.params, {required this.finish})
      : super.implementation();
  final bool finish;
  late LessonTestDelegate delegate;
  String? file;
  String? html;
  NavigationDecision? initialDecision;
  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> enableZoom(bool enabled) async {}
  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
      PlatformNavigationDelegate handler) async {
    delegate = handler as LessonTestDelegate;
  }

  @override
  Future<void> runJavaScript(String script) async {}
  @override
  Future<void> loadFile(String path) async {
    file = path;
    html = File(path).readAsStringSync();
    final uri = Uri.file(path).toString();
    initialDecision = await delegate
        .navigate!(NavigationRequest(url: uri, isMainFrame: true));
    if (initialDecision == NavigationDecision.navigate && finish) {
      delegate.finished?.call(uri);
    }
  }
}

class LessonTestWidget extends PlatformWebViewWidget {
  LessonTestWidget(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) =>
      const SizedBox(key: ValueKey('local-webview'));
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late Directory docs;
  late LessonTestPlatform platform;
  setUp(() {
    docs = Directory.systemTemp.createTempSync('erydu-local-document-');
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => docs.path);
    platform = LessonTestPlatform();
    WebViewPlatform.instance = platform;
  });
  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), null);
    if (docs.existsSync()) docs.deleteSync(recursive: true);
  });

  Future<void> openLesson(WidgetTester tester, {bool math = false}) async {
    final local = File('${docs.path}/diagram.png').uri.toString();
    await tester.pumpWidget(withUiLocale(MaterialApp(
        home: Scaffold(
            body: LessonLayoutView(
      lessonId: 'downloaded',
      title: 'Saved lesson',
      layout: LessonLayout(
          html: math
              ? '<div data-math-lesson="lesson-01"></div>'
              : '<p>Saved lesson</p><img src="$local">',
          css: ''),
      blocks: math
          ? [
              SchoolBlock(id: 'document', type: 'paragraph', props: {
                'mathematicsDocumentHtml':
                    '<!doctype html><html><head></head><body><img src="$local"></body></html>'
              })
            ]
          : [],
      initialAnswers: const {},
      lang: 'ar',
      keyOf: (b) => b.id,
      isInteractive: (_) => false,
      onAnswer: (_) {},
    )))));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump();
    }
  }

  testWidgets('downloaded document initial file navigation clears the shimmer',
      (tester) async {
    await openLesson(tester);
    expect(platform.controller.file, isNotNull);
    expect(platform.controller.initialDecision, NavigationDecision.navigate);
    expect(platform.controller.html, contains('data:font/ttf;base64,'));
    expect(platform.controller.html, isNot(contains('fonts.googleapis.com')));
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(DbLessonShimmer), findsNothing);
    final current = Uri.file(platform.controller.file!);
    expect(
        await platform.controller.delegate.navigate!(NavigationRequest(
            url: current.replace(fragment: 'section-2').toString(),
            isMainFrame: true)),
        NavigationDecision.navigate);
    expect(
        await platform.controller.delegate.navigate!(NavigationRequest(
            url: Uri.file('${docs.path}/other-file.html').toString(),
            isMainFrame: true)),
        NavigationDecision.prevent);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a stalled document ends with retry instead of infinite shimmer',
      (tester) async {
    platform.finish = false;
    await openLesson(tester);
    expect(platform.controller.initialDecision, NavigationDecision.navigate);
    await tester.pump(const Duration(seconds: 16));
    expect(find.byType(DbLessonShimmer), findsNothing);
    expect(find.byType(DbEmptyState), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('downloaded mathematics documents use the same allowed file path',
      (tester) async {
    await openLesson(tester, math: true);
    expect(platform.controller.file, isNotNull);
    expect(platform.controller.initialDecision, NavigationDecision.navigate);
    await tester.pump();
    expect(find.byType(DbLessonShimmer), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
