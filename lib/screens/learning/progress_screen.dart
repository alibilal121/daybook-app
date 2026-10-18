import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/db/db.dart';
import '../../widgets/learning/xp_badge.dart';
import '../../core/i18n/l10n.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({
    super.key,
    required this.courseId,
    required this.courseName,
  });
  final String courseId;
  final String courseName;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final lp = context.read<LearningProvider>();
    await lp.loadProgress(force: true);
    await lp.loadUnits(widget.courseId, force: true);
    for (final u in lp.unitsFor(widget.courseId)) {
      await lp.loadLessons(u.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.courseName)),
      body: Consumer<LearningProvider>(
        builder: (context, lp, _) {
          Widget child;
          if (lp.loadingProgress && lp.progress == null) {
            child = const Padding(
              key: ValueKey('loading'),
              padding: EdgeInsets.all(DbSpace.x4),
              child: Column(
                children: [
                  DbCourseCardSkeleton(),
                  SizedBox(height: DbSpace.x4),
                  DbListSkeleton(rows: 4, showAvatar: false),
                ],
              ),
            );
          } else {
            final units = lp.unitsFor(widget.courseId);
            final progress = lp.progress;

            if (units.isEmpty) {
              child = DbEmptyState(
                key: const ValueKey('empty'),
                icon: LucideIcons.bookOpen,
                title: context.t('auto.no_units_yet'),
                actionLabel: context.t('common.retry'),
                onAction: _load,
              );
            } else {
              int totalLessons = 0;
              int completedLessons = 0;
              for (final u in units) {
                final lessons = lp.lessonsFor(u.id);
                totalLessons += lessons.length;
                for (final l in lessons) {
                  if (lp.isLessonCompleted(l.id)) completedLessons++;
                }
              }
              final pct =
                  totalLessons > 0 ? (completedLessons / totalLessons) : 0.0;

              child = SingleChildScrollView(
                key: const ValueKey('loaded'),
                padding: const EdgeInsets.all(DbSpace.x4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Header card — the hero of this screen ──
                    DbCard(
                      color: c.primary,
                      borderColor: c.primary,
                      padding: const EdgeInsets.all(DbSpace.x5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.t('auto.course_progress'),
                            style: DbType.label.copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(height: DbSpace.x1),
                          Text(
                            context.t('today.percentComplete', {'n': ((pct * 100).round()).toString()}),
                            style: DbType.display.copyWith(color: Colors.white),
                          ),
                          const SizedBox(height: DbSpace.x3),
                          ClipRRect(
                            borderRadius: DbRadius.rPill,
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 8,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.24),
                              valueColor:
                                  const AlwaysStoppedAnimation(Colors.white),
                            ),
                          ),
                          const SizedBox(height: DbSpace.x3),
                          Text(
                            context.t('ui.of_lessons_done', {'v0': (completedLessons).toString(), 'v1': (totalLessons).toString()}),
                            style: DbType.caption.copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                          if (progress != null) ...[
                            const SizedBox(height: DbSpace.x2),
                            Row(
                              children: [
                                XPBadge(xp: progress.totalXp, small: true),
                                const SizedBox(width: DbSpace.x2),
                                if (progress.streak > 0)
                                  DbPill(
                                    label: '${progress.streak}',
                                    icon: LucideIcons.flame,
                                    color: Colors.white,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: DbSpace.x5),

                    DbSectionHeader(title: context.t('learn.units')),

                    // ── Units list ──
                    ...units.map((u) {
                      final lessons = lp.lessonsFor(u.id);
                      final done = lessons
                          .where((l) => lp.isLessonCompleted(l.id))
                          .length;
                      final unitPct =
                          lessons.isNotEmpty ? done / lessons.length : 0.0;
                      final complete = unitPct >= 1.0;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: DbSpace.x3),
                        child: DbCard(
                          padding: const EdgeInsets.all(DbSpace.x3 + 2),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: complete
                                      ? c.success.withValues(alpha: 0.15)
                                      : c.primarySubtle,
                                  borderRadius: DbRadius.rLg,
                                ),
                                alignment: Alignment.center,
                                child: EryduSymbol(
                                  icon: complete
                                      ? LucideIcons.checkCircle
                                      : LucideIcons.bookOpen,
                                  size: 34,
                                  color: complete ? c.success : c.primary,
                                ),
                              ),
                              const SizedBox(width: DbSpace.x3),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(u.title,
                                        style: DbType.title
                                            .copyWith(color: c.text)),
                                    const SizedBox(height: 4),
                                    Text(
                                      context.t('common.lessonsRatio', {'done': (done).toString(), 'goal': (lessons.length).toString()}),
                                      style: DbType.caption
                                          .copyWith(color: c.textMuted),
                                    ),
                                    const SizedBox(height: DbSpace.x2),
                                    ClipRRect(
                                      borderRadius: DbRadius.rPill,
                                      child: LinearProgressIndicator(
                                        value: unitPct,
                                        minHeight: 5,
                                        backgroundColor: c.surfaceAlt,
                                        valueColor: AlwaysStoppedAnimation(
                                          complete ? c.success : c.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            }
          }

          return AnimatedSwitcher(
            duration: DbMotion.base,
            switchInCurve: DbMotion.easeOut,
            switchOutCurve: DbMotion.easeIn,
            child: child,
          );
        },
      ),
    );
  }
}
