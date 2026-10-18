import 'package:flutter/material.dart';
import 'lesson_webview_screen.dart';

/// Uses the same book tabs, written-answer autosave and reviewed results as web.
class MockExamListScreen extends StatelessWidget {
  const MockExamListScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const LessonWebViewScreen(lessonId: '', schoolExams: true);
}
