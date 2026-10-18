import 'package:flutter/material.dart';
import 'lesson_webview_screen.dart';
import '../../../core/i18n/l10n.dart';

/// Both textbook mistakes and spaced school-skill practice use the same
/// authenticated, saved review flow as the learner website.
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key, this.embedded = false});
  final bool embedded;
  @override
  Widget build(BuildContext context) {
    if (embedded) {
      // Open one dedicated review route rather than retaining an authenticated
      // WebView and a back interceptor inside an inactive language-review tab.
      return Center(
          child: FilledButton.icon(
        icon: const Icon(Icons.school_outlined),
        label: Text(context.t('nav.review')),
        onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ReviewScreen())),
      ));
    }
    return const LessonWebViewScreen(lessonId: '', schoolReview: true);
  }
}
