import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../pro/pro_banner.dart';

import '../../providers/content_provider.dart';
import '../../providers/gamification_provider.dart';
import '../../providers/learn_path_provider.dart';
import '../../widgets/learning/unit_section.dart';
import '../../core/i18n/l10n.dart';

class LearnPathScreen extends StatefulWidget {
  const LearnPathScreen({super.key});

  @override
  State<LearnPathScreen> createState() => _LearnPathScreenState();
}

class _LearnPathScreenState extends State<LearnPathScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lp = context.read<LearnPathProvider>();
      final gp = context.read<GamificationProvider>();
      debugPrint('LearnPathScreen: loading...');
      await lp.loadAll();
      debugPrint('LearnPathScreen: loaded — enrolled=${lp.enrolled.length} '
          'active=${lp.path.active?.name ?? "none"} '
          'units=${lp.path.units.length}');
      gp.loadSummary();
      final courseId = lp.path.active?.id;
      if (mounted && courseId != null && courseId.isNotEmpty) {
        context.read<ContentProvider>().loadStories(courseId);
      }
    });
  }

  Future<void> _openCoursePicker() async {
    await Navigator.pushNamed(context, '/courses-picker');
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      bottomNavigationBar: const ProBanner(),
      body: SafeArea(
        child: Consumer<LearnPathProvider>(
          builder: (context, lp, _) {
            // If still loading, show a path-shaped skeleton.
            if (lp.loading && lp.enrolled.isEmpty) {
              return const _LearnPathSkeleton();
            }

            // First-time: no enrollment at all → auto-route to picker.
            // IMPORTANT: only fire once loading has finished, otherwise we
            // bounce the user back before the fetch even completes.
            if (!lp.loading && !lp.hasAnyEnrollment) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && !lp.loading && !lp.hasAnyEnrollment) {
                  debugPrint(
                      'LearnPathScreen: no enrollment — going to picker');
                  Navigator.pushReplacementNamed(context, '/courses-picker');
                }
              });
              return const SizedBox.shrink();
            }

            // No active course (edge case) → force picker
            if (!lp.hasActiveCourse) {
              return _EmptyState(onPick: _openCoursePicker);
            }

            final path = lp.path;
            final active = path.active!;

            return RefreshIndicator(
              color: c.primary,
              onRefresh: lp.loadAll,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // ── Top bar (sticky) ──
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _LearnTopBarDelegate(
                      courseIcon: active.icon,
                      streak: path.progress.streak,
                      hearts: path.progress.hearts,
                      xp: path.progress.totalXp,
                      onCourseTap: _openCoursePicker,
                    ),
                  ),

                  // ── Units ──
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final unit = path.units[i];
                        return UnitSection(
                          unit: unit,
                          unitIndex: i,
                          progress: path.progress,
                          activeLessonId: path.activeLessonId,
                          stories: context
                              .watch<ContentProvider>()
                              .storiesFor(active.id)
                              .where((s) => s.unitId == unit.id)
                              .toList(),
                          onStoryTap: (story) => Navigator.pushNamed(context, '/story',
                              arguments: {'storyId': story.id}),
                          onLessonTap: (lesson) {
                            Navigator.pushNamed(
                              context,
                              '/exercise',
                              arguments: {
                                'lessonId': lesson.id,
                                'lessonTitle': lesson.title,
                                'unitTitle': unit.title,
                              },
                            ).then((_) {
                              if (mounted) lp.loadAll();
                            });
                          },
                        );
                      },
                      childCount: path.units.length,
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ── Empty state ─────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onPick});
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return DbEmptyState(
      icon: LucideIcons.bookOpen,
      title: context.t('learn.pickCourse'),
      actionLabel: context.t('learn.browseCourses'),
      onAction: onPick,
    );
  }
}

// ── Loading skeleton — sticky bar + a couple of path units ──
class _LearnPathSkeleton extends StatelessWidget {
  const _LearnPathSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(DbSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DbGamificationBarSkeleton(),
          SizedBox(height: DbSpace.x6),
          DbCourseCardSkeleton(),
          SizedBox(height: DbSpace.x6),
          DbCourseCardSkeleton(),
        ],
      ),
    );
  }
}

// ── Sticky top bar with course + hearts + streak + xp ──
class _LearnTopBarDelegate extends SliverPersistentHeaderDelegate {
  _LearnTopBarDelegate({
    required this.courseIcon,
    required this.streak,
    required this.hearts,
    required this.xp,
    required this.onCourseTap,
  });
  final String courseIcon;
  final int streak;
  final int hearts;
  final int xp;
  final VoidCallback onCourseTap;

  static const double _height = 64;

  @override
  double get minExtent => _height;
  @override
  double get maxExtent => _height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final c = DbColors.of(context);
    return SizedBox(
      height: _height,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(bottom: BorderSide(color: c.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: DbSpace.x3),
        child: Row(
          children: [
            // Back button — exits Learn screen
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(LucideIcons.arrowLeft, size: 22),
            ),
            // Course icon — tap to switch course
            GestureDetector(
              onTap: onCourseTap,
              child: Container(
                padding: const EdgeInsets.all(DbSpace.x1 + 2),
                child: Text(courseIcon, style: const TextStyle(fontSize: 28)),
              ),
            ),
            const Spacer(),
            _TopStat(
              icon: LucideIcons.flame,
              value: '$streak',
              color: c.accent,
            ),
            const SizedBox(width: DbSpace.x3),
            _TopStat(
              icon: LucideIcons.zap,
              value: '$xp',
              color: c.warning,
            ),
            const SizedBox(width: DbSpace.x3),
            _TopStat(
              icon: LucideIcons.heart,
              value: '$hearts',
              color: c.danger,
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _LearnTopBarDelegate old) =>
      old.streak != streak ||
      old.hearts != hearts ||
      old.xp != xp ||
      old.courseIcon != courseIcon;
}

class _TopStat extends StatelessWidget {
  const _TopStat({
    required this.icon,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 4),
        Text(value, style: DbType.title.copyWith(color: color)),
      ],
    );
  }
}
