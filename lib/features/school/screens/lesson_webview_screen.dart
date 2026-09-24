import 'package:flutter/material.dart';
import 'lesson_screen.dart';

/// Backwards-compatible shim.
///
/// The old WebView route loaded the React website inside the app. Custom
/// layout lessons now build their page locally in [LessonScreen], so this
/// class just forwards. Kept so `app.dart` and `/adventure/gate` keep working
/// without changes.
class LessonWebViewScreen extends StatelessWidget {
  const LessonWebViewScreen({
    super.key,
    required this.lessonId,
    this.baseUrl,
  });

  final String lessonId;

  /// Ignored — kept for the old route signature.
  final String? baseUrl;

  @override
  Widget build(BuildContext context) => LessonScreen(lessonId: lessonId);
}
