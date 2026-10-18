import 'package:daybook_app/features/school/providers/school_provider.dart';
import 'package:daybook_app/features/school/screens/downloads_screen.dart';
import 'package:daybook_app/features/school/services/lesson_download_manager.dart';
import 'package:daybook_app/screens/learning/downloads_screen.dart';
import 'package:daybook_app/screens/learning/services/course_download_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'helpers/ui_test_locale.dart';

class SchoolIndex extends ChangeNotifier implements SchoolProvider {
  @override
  Map<String, dynamic>? get curriculum => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class SavedSchoolLessons extends ChangeNotifier
    implements LessonDownloadManager {
  @override
  Future<List<Map<String, dynamic>>> allDownloadRows() async => [
        {
          'lesson_id': 'biology',
          'lang': 'ar',
          'status': 'complete',
          'title': 'Cells',
          'content_json': '{}'
        }
      ];
  @override
  Future<List<Map<String, dynamic>>> mediaFilesFor(String lessonId) async => [];
  @override
  LessonDlProgress progressOf(String lessonId, {String? lang}) =>
      const LessonDlProgress(status: LessonDlStatus.complete, percent: 1);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class SavedLanguageLessons extends ChangeNotifier
    implements CourseDownloadManager {
  @override
  List<LearningDownloadProgress> get downloads => const [
        LearningDownloadProgress(
            lessonId: 'english-1',
            title: 'Hello',
            status: LearningDownloadStatus.complete)
      ];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  testWidgets('school library opens saved lesson in its downloaded language',
      (tester) async {
    final manager = SavedSchoolLessons();
    final school = SchoolIndex();
    Map? arguments;
    await tester.pumpWidget(withUiLocale(MultiProvider(
        providers: [
          ChangeNotifierProvider<LessonDownloadManager>.value(value: manager),
          ChangeNotifierProvider<SchoolProvider>.value(value: school),
        ],
        child: MaterialApp(
            home: const DownloadsScreen(),
            onGenerateRoute: (settings) {
              arguments = settings.arguments as Map;
              return MaterialPageRoute(
                  builder: (_) => const Scaffold(body: Text('Local lesson')));
            }))));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open lesson'));
    await tester.pumpAndSettle();
    expect(arguments, {'lessonId': 'biology', 'lang': 'ar'});
    expect(find.text('Local lesson'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    manager.dispose();
    school.dispose();
  });

  testWidgets('language library opens a downloaded exercise directly',
      (tester) async {
    final manager = SavedLanguageLessons();
    Map? arguments;
    await tester.pumpWidget(
        withUiLocale(ChangeNotifierProvider<CourseDownloadManager>.value(
            value: manager,
            child: MaterialApp(
                home: const LearningDownloadsScreen(),
                onGenerateRoute: (settings) {
                  arguments = settings.arguments as Map;
                  return MaterialPageRoute(
                      builder: (_) =>
                          const Scaffold(body: Text('Local exercise')));
                }))));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open lesson'));
    await tester.pumpAndSettle();
    expect(arguments, {'lessonId': 'english-1', 'lessonTitle': 'Hello'});
    expect(find.text('Local exercise'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    manager.dispose();
  });
}
