import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../providers/gamification_provider.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/db/db.dart';
import '../../widgets/gamification/gamification_bar.dart';
import '../../widgets/learning/daily_goal_widget.dart';
import 'course_detail_screen.dart';
import 'services/course_download_manager.dart';
import '../../core/i18n/l10n.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key, this.browse = false});

  /// When true, always show the catalog — do not auto-open the user's
  /// last course. Mirrors React's `/learn?browse=1`.
  final bool browse;

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  // Guards the catalog from flashing before we know whether there's a
  // saved course to show instead (see build()).
  bool _hydrated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lp = context.read<LearningProvider>();
      final gp = context.read<GamificationProvider>();

      // Hydrate the persisted language + course choice from disk.
      await lp.hydratePersistedChoice();
      if (!mounted) return;
      setState(() => _hydrated = true);

      // A saved course renders CourseDetailScreen embedded instead of the
      // catalog (see build()) — unless the user explicitly asked to browse
      // (tapped the globe) — so the catalog's own data only needs loading
      // when the catalog is actually what's showing.
      final String? savedId = lp.learningCourseId;
      if (!widget.browse && savedId != null && savedId.isNotEmpty) return;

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

  void _onCourseTap(dynamic course) {
    // Winding path — CourseDetailScreen, not the older flat UnitsScreen.
    Navigator.pushNamed(
      context,
      '/learn/course',
      arguments: {'courseId': course.id, 'courseName': course.name},
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Consumer2<LearningProvider, GamificationProvider>(
      builder: (context, lp, gp, _) {
        // Show the saved course's unit path in place of the catalog —
        // embedded, so the shell's app bar and floating bottom nav stay
        // put instead of this pushing a separate fullscreen route (which
        // would leave the bottom nav behind it). Matches the picker/
        // enrolled pattern already used for the School tab.
        final savedId = lp.learningCourseId;
        if (!widget.browse && savedId != null && savedId.isNotEmpty) {
          return CourseDetailScreen(courseId: savedId, embedded: true);
        }
        if (!_hydrated) {
          return const Padding(
            padding: EdgeInsets.all(DbSpace.x5),
            child: DbCourseCardSkeleton(),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;

            return RefreshIndicator(
              onRefresh: _refresh,
              color: c.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  wide ? DbSpace.x10 : DbSpace.x5,
                  wide ? DbSpace.x8 : DbSpace.x5,
                  wide ? DbSpace.x10 : DbSpace.x5,
                  wide ? DbSpace.x8 : DbSpace.x5 + kBottomNavReserve,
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
                                  onStreakTap: () =>
                                      Navigator.pushNamed(context, '/quests'),
                                  onLevelTap: () => Navigator.pushNamed(
                                      context, '/learn/achievements'),
                                ),
                        ),
                        // Hearts/gems/streak/level already deep-link from
                        // the bar above — leaderboard is the one gamification
                        // shortcut that doesn't, so it gets its own row.
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            DbButton(
                              label: context.t('auto.downloads'),
                              icon: LucideIcons.downloadCloud,
                              variant: DbButtonVariant.ghost,
                              size: DbButtonSize.sm,
                              onPressed: () => Navigator.pushNamed(
                                  context, '/learn/downloads'),
                            ),
                            DbButton(
                              label: context.t('leaderboard.title'),
                              icon: LucideIcons.barChart3,
                              variant: DbButtonVariant.ghost,
                              size: DbButtonSize.sm,
                              onPressed: () => Navigator.pushNamed(
                                  context, '/gamification/leaderboard'),
                            ),
                          ],
                        ),

                        // ── Daily goal ──
                        if (lp.dailyGoal != null) ...[
                          const SizedBox(height: DbSpace.x4),
                          DailyGoalWidget(goal: lp.dailyGoal!),
                        ],

                        // ── Courses heading ──
                        DbSectionHeader(
                          title: context.t('learn.courses'),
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
                                        padding:
                                            EdgeInsets.only(bottom: DbSpace.x3),
                                        child: DbCourseCardSkeleton(),
                                      ),
                                  ],
                                )
                              : lp.courses.isEmpty
                                  ? DbEmptyState(
                                      key: const ValueKey('empty'),
                                      icon: LucideIcons.graduationCap,
                                      title: context.t('learn.noCourses'),
                                      body: context.t(
                                          'auto.courses_you_enrol_in_will_appear_here'),
                                      actionLabel: context.t('auto.refresh'),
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
                                              onTap: () => _onCourseTap(course),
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

          // Trailing — download + progress + chevron
          const SizedBox(width: DbSpace.x2),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () {
                      context
                          .read<CourseDownloadManager>()
                          .enqueueCourse(course.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Downloading "${course.name}" for offline use…'),
                        ),
                      );
                    },
                    icon: Icon(LucideIcons.downloadCloud,
                        size: 18, color: c.textMuted),
                    tooltip: context.t('auto.download_for_offline'),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (onProgressTap != null)
                    IconButton(
                      onPressed: onProgressTap,
                      icon: Icon(LucideIcons.barChart,
                          size: 18, color: c.textMuted),
                      tooltip: context.t('quests.progress'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              Icon(LucideIcons.chevronRight, size: 18, color: c.textFaint),
            ],
          ),
        ],
      ),
    );
  }
}
