import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../providers/gamification_provider.dart';
import '../../providers/learn_path_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/learning/unit_section.dart';
import '../../widgets/common/duo_button.dart';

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
    });
  }

  Future<void> _openCoursePicker() async {
    await Navigator.pushNamed(context, '/courses-picker');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<LearnPathProvider>(
          builder: (context, lp, _) {
            // If still loading, show spinner
            if (lp.loading && lp.enrolled.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: DuoPalette.green),
              );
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
              color: DuoPalette.green,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📚', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            const Text(
              'Pick a course to start',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: DuoPalette.neutral700,
              ),
            ),
            const SizedBox(height: 20),
            DuoButton(
              label: 'Browse courses',
              onPressed: onPick,
              variant: DuoButtonVariant.secondary,
              size: DuoButtonSize.lg,
            ),
          ],
        ),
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
    return SizedBox(
      height: _height,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            bottom: BorderSide(color: DuoPalette.neutral200, width: 2),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            // Back button — exits Learn screen
            GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 24,
                  color: AppColors.neutral700,
                ),
              ),
            ),
            const SizedBox(width: 2),
            // Course icon — tap to switch course
            GestureDetector(
              onTap: onCourseTap,
              child: Container(
                padding: const EdgeInsets.all(6),
                child: Text(courseIcon, style: const TextStyle(fontSize: 28)),
              ),
            ),
            const Spacer(),
            _TopStat(
              icon: '🔥',
              value: '$streak',
              color: const Color(0xFFF97316),
            ),
            const SizedBox(width: 12),
            _TopStat(
              icon: '💎',
              value: '$xp',
              color: DuoPalette.sky,
            ),
            const SizedBox(width: 12),
            _TopStat(
              icon: '❤️',
              value: '$hearts',
              color: DuoPalette.rose,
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
  final String icon;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
