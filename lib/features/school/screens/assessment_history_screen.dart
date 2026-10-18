import 'package:flutter/material.dart';
import 'lesson_webview_screen.dart';

/// Written results retain pending-review state and open the full review.
class AssessmentHistoryScreen extends StatelessWidget {
  const AssessmentHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) => const LessonWebViewScreen(
      lessonId: '', schoolExams: true, examHistory: true);
}
