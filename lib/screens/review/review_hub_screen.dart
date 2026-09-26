import 'package:flutter/material.dart';

import '../../core/i18n/l10n.dart';
import '../../features/school/screens/review_screen.dart';
import '../../widgets/db/db.dart';
import '../learning/mistakes_review_screen.dart';
import '../learning/vocab_review_screen.dart';

/// One place for everything due for review: language words (spaced
/// repetition), school skills (school SRS) and recent mistakes.
/// Mirrors React pages/review/ReviewHub.jsx.
class ReviewHub extends StatelessWidget {
  const ReviewHub({super.key, this.initialTab = 0, this.courseId});

  /// 0 = words, 1 = school, 2 = mistakes.
  final int initialTab;
  final String? courseId;

  static int tabFor(String? name) =>
      const {'school': 1, 'mistakes': 2}[name] ?? 0;

  String _tr(BuildContext context, String key, String fallback) {
    final v = context.t(key);
    return v == key ? fallback : v;
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab.clamp(0, 2),
      child: Column(
        children: [
          Material(
            color: c.surface,
            child: TabBar(
              labelColor: c.primary,
              unselectedLabelColor: c.textMuted,
              indicatorColor: c.primary,
              tabs: [
                Tab(text: _tr(context, 'review.words', 'Words')),
                Tab(text: _tr(context, 'review.school', 'School')),
                Tab(text: context.t('page.mistakes')),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                VocabReviewPanel(courseId: courseId),
                const ReviewScreen(embedded: true),
                const MistakesReviewScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standalone route version (pushed from deep links / old URLs).
class ReviewHubScreen extends StatelessWidget {
  const ReviewHubScreen({super.key, this.initialTab = 0, this.courseId});
  final int initialTab;
  final String? courseId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DbColors.of(context).bg,
      appBar: AppBar(title: Text(context.t('page.review'))),
      body: ReviewHub(initialTab: initialTab, courseId: courseId),
    );
  }
}
