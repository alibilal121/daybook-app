import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../providers/gamification_provider.dart';
import '../../providers/learning_provider.dart';
import '../../providers/payment_provider.dart';
import '../../core/payments/checkout.dart';
import '../../widgets/db/db.dart';
import '../../widgets/gamification/gamification_bar.dart';
import '../../widgets/learning/daily_goal_widget.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lp = context.read<LearningProvider>();
      final gp = context.read<GamificationProvider>();
      lp.loadCourses();
      lp.loadProgress();
      lp.loadDailyGoal();
      gp.loadSummary();
    });
  }

  Future<void> _refresh() async {
    final lp = context.read<LearningProvider>();
    final gp = context.read<GamificationProvider>();
    await lp.loadCourses(force: true);
    await lp.loadProgress(force: true);
    await lp.loadDailyGoal();
    await gp.loadSummary(force: true);
  }

  Future<void> _onCourseTap(course) async {
    final pay = context.read<PaymentProvider>();
    if (!pay.loading && pay.orders.isEmpty) {
      pay.loadOrders();
    }
    final hasAccess = pay.orders.any(
      (o) => o.courseId == course.id && o.isPaid,
    );
    if (!hasAccess) {
      final wantsBuy = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(course.name),
          content: const Text(
              'This course requires a purchase to unlock.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              icon: const Icon(LucideIcons.lock, size: 16),
              onPressed: () => Navigator.pop(ctx, true),
              label: const Text('Unlock'),
            ),
          ],
        ),
      );
      if (wantsBuy == true && mounted) {
        await startCourseCheckout(context, courseId: course.id);
      }
      return;
    }
    if (!mounted) return;
    Navigator.pushNamed(
      context,
      '/units',
      arguments: {'courseId': course.id, 'courseName': course.name},
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Consumer2<LearningProvider, GamificationProvider>(
      builder: (context, lp, gp, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;

            return RefreshIndicator(
              onRefresh: _refresh,
              color: c.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                  vertical: wide ? DbSpace.x8 : DbSpace.x5,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Gamification strip ──
                        AnimatedSwitcher(
                          duration: DbMotion.base,
                          switchInCurve: DbMotion.easeOut,
                          switchOutCurve: DbMotion.easeIn,
                          child: gp.loadingSummary && gp.summary == null
                              ? const DbGamificationBarSkeleton(
                                  key: ValueKey('loading'))
                              : GamificationBar(
                                  key: const ValueKey('loaded'),
                                  onHeartsTap: () => Navigator.pushNamed(
                                      context, '/gem-store'),
                                  onGemsTap: () => Navigator.pushNamed(
                                      context, '/gem-store'),
                                  onStreakTap: () => Navigator.pushNamed(
                                      context, '/quests'),
                                  onLevelTap: () => Navigator.pushNamed(
                                      context, '/learn/achievements'),
                                ),
                        ),
                        // Hearts/gems/streak/level already deep-link from
                        // the bar above — leaderboard is the one gamification
                        // shortcut that doesn't, so it gets its own row.
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: DbButton(
                            label: 'Leaderboard',
                            icon: LucideIcons.barChart3,
                            variant: DbButtonVariant.ghost,
                            size: DbButtonSize.sm,
                            onPressed: () => Navigator.pushNamed(
                                context, '/gamification/leaderboard'),
                          ),
                        ),

                        // ── Daily goal ──
                        if (lp.dailyGoal != null) ...[
                          const SizedBox(height: DbSpace.x4),
                          DailyGoalWidget(goal: lp.dailyGoal!),
                        ],

                        // ── Courses heading ──
                        DbSectionHeader(
                          title: 'Courses',
                          actionLabel: lp.courses.isEmpty
                              ? null
                              : '${lp.courses.length}',
                          onAction: null,
                        ),

                        // ── Courses list ──
                        AnimatedSwitcher(
                          duration: DbMotion.base,
                          switchInCurve: DbMotion.easeOut,
                          switchOutCurve: DbMotion.easeIn,
                          child: lp.loadingCourses && lp.courses.isEmpty
                              ? Column(
                                  key: const ValueKey('loading'),
                                  children: [
                                    for (var i = 0; i < 4; i++)
                                      const Padding(
                                        padding: EdgeInsets.only(
                                            bottom: DbSpace.x3),
                                        child: DbCourseCardSkeleton(),
                                      ),
                                  ],
                                )
                              : lp.courses.isEmpty
                                  ? DbEmptyState(
                                      key: const ValueKey('empty'),
                                      icon: LucideIcons.graduationCap,
                                      title: 'No courses yet',
                                      body:
                                          'Courses you enrol in will appear here.',
                                      actionLabel: 'Refresh',
                                      onAction: () =>
                                          lp.loadCourses(force: true),
                                    )
                                  : Column(
                                      key: const ValueKey('loaded'),
                                      children: [
                                        for (final course in lp.courses)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: DbSpace.x3),
                                            child: _CourseCard(
                                              course: course,
                                              onTap: () =>
                                                  _onCourseTap(course),
                                              onProgressTap: () =>
                                                  Navigator.pushNamed(
                                                context,
                                                '/progress',
                                                arguments: {
                                                  'courseId': course.id,
                                                  'courseName': course.name,
                                                },
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                        ),

                        const SizedBox(height: DbSpace.x6),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Course card
// ═══════════════════════════════════════════════════════════════════
class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.onTap,
    this.onProgressTap,
  });

  final dynamic course;
  final VoidCallback onTap;
  final VoidCallback? onProgressTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return DbCard(
      onTap: onTap,
      padding: const EdgeInsets.all(DbSpace.x4),
      child: Row(
        children: [
          // Icon tile
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: c.primarySubtle,
              borderRadius: DbRadius.rLg,
            ),
            alignment: Alignment.center,
            child: Text(
              course.icon ?? '📘',
              style: const TextStyle(fontSize: 26),
            ),
          ),
          const SizedBox(width: DbSpace.x4),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  course.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.titleLg.copyWith(color: c.text),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (course.language != null) ...[
                      Text(
                        course.language,
                        style: DbType.caption.copyWith(
                          color: c.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: DbSpace.x2),
                    ],
                    if (course.level != null)
                      DbPill(label: course.level, color: c.textMuted),
                  ],
                ),
                if (course.description != null &&
                    course.description!.isNotEmpty) ...[
                  const SizedBox(height: DbSpace.x2),
                  Text(
                    course.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.body.copyWith(color: c.textMuted),
                  ),
                ],
              ],
            ),
          ),

          // Trailing — progress + chevron
          const SizedBox(width: DbSpace.x2),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (onProgressTap != null)
                IconButton(
                  onPressed: onProgressTap,
                  icon: Icon(LucideIcons.barChart,
                      size: 18, color: c.textMuted),
                  tooltip: 'Progress',
                  visualDensity: VisualDensity.compact,
                ),
              Icon(LucideIcons.chevronRight,
                  size: 18, color: c.textFaint),
            ],
          ),
        ],
      ),
    );
  }
}
