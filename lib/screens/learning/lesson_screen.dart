import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/lesson.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/db/db.dart';
import '../../core/rewards/rewards_service.dart';
import '../../core/i18n/l10n.dart';

class LessonsScreen extends StatefulWidget {
  final String unitId;
  final String? unitTitle;

  const LessonsScreen({
    super.key,
    required this.unitId,
    this.unitTitle,
  });

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lp = context.read<LearningProvider>();
      await lp.loadLessons(widget.unitId, force: true);
      await lp.loadProgress();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(widget.unitTitle ?? context.t('common.lessons'))),
      body: SafeArea(
        child: Consumer<LearningProvider>(
          builder: (context, lp, _) {
            final lessons = lp.lessonsFor(widget.unitId);
            final completedCount =
                lessons.where((l) => lp.isLessonCompleted(l.id)).length;
            final loading = lessons.isEmpty && lp.loadingProgress;

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;

                return SingleChildScrollView(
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
                          Text(
                            lessons.isEmpty
                                ? context.t('common.loading')
                                : context.t('ui.of_lessons_complete', {'v0': (completedCount).toString(), 'v1': (lessons.length).toString()}),
                            style: DbType.body.copyWith(color: c.textMuted),
                          ),
                          const SizedBox(height: DbSpace.x4),

                          if (lessons.isNotEmpty)
                            ClipRRect(
                              borderRadius: DbRadius.rPill,
                              child: LinearProgressIndicator(
                                value: completedCount / lessons.length,
                                minHeight: 10,
                                backgroundColor: c.surfaceAlt,
                                valueColor: AlwaysStoppedAnimation(c.primary),
                              ),
                            ),

                          const SizedBox(height: DbSpace.x6),

                          DbSectionHeader(title: context.t('common.lessons')),

                          AnimatedSwitcher(
                            duration: DbMotion.base,
                            switchInCurve: DbMotion.easeOut,
                            switchOutCurve: DbMotion.easeIn,
                            child: loading
                                ? Column(
                                    key: const ValueKey('loading'),
                                    children: const [
                                      DbCourseCardSkeleton(),
                                      SizedBox(height: DbSpace.x3),
                                      DbCourseCardSkeleton(),
                                      SizedBox(height: DbSpace.x3),
                                      DbCourseCardSkeleton(),
                                    ],
                                  )
                                : lessons.isEmpty
                                    ? DbEmptyState(
                                        key: const ValueKey('empty'),
                                        icon: LucideIcons.bookOpen,
                                        title: context.t('auto.no_lessons_yet'),
                                        body: context.t('auto.this_unit_has_no_lessons_yet'),
                                      )
                                    : Column(
                                        key: const ValueKey('loaded'),
                                        children: [
                                          for (final lesson in lessons)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: DbSpace.x3),
                                              child: _LessonRow(
                                                lesson: lesson,
                                                completed: lp
                                                    .isLessonCompleted(
                                                        lesson.id),
                                                onTap: () => Navigator.pushNamed(
                                                  context,
                                                  '/exercise',
                                                  arguments: {
                                                    'lessonId': lesson.id,
                                                    'lessonTitle':
                                                        lesson.title,
                                                    'unitTitle':
                                                        widget.unitTitle,
                                                  },
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                          ),

                          const SizedBox(height: DbSpace.x6),

                          if (lessons.isNotEmpty)
                            DbButton(
                              label: context.t('auto.back_to_learn'),
                              variant: DbButtonVariant.secondary,
                              size: DbButtonSize.lg,
                              expand: true,
                              onPressed: () => Navigator.pushReplacementNamed(
                                context,
                                '/learn',
                              ),
                            ),

                          const SizedBox(height: DbSpace.x6),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({
    required this.lesson,
    required this.onTap,
    this.completed = false,
  }) : locked = false;

  final Lesson lesson;
  final bool completed;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final accent = completed
        ? c.success
        : lesson.isCheckpoint
            ? c.warning
            : lesson.isStory
                ? c.info
                : c.primary;
    final icon = lesson.isCheckpoint
        ? LucideIcons.target
        : lesson.isStory
            ? LucideIcons.bookOpen
            : completed
                ? LucideIcons.check
                : LucideIcons.graduationCap;

    return Opacity(
      opacity: locked ? 0.55 : 1.0,
      child: DbCard(
        onTap: locked ? null : onTap,
        borderColor: completed ? c.success.withValues(alpha: 0.4) : null,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: DbRadius.rMd,
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: accent, size: 18),
            ),
            const SizedBox(width: DbSpace.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(lesson.title, style: DbType.title.copyWith(color: c.text)),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        context.t('ui.xp_c8e5f6', {'v0': (RewardsService.instance.get('lesson_complete', lesson.xpReward)).toString()}),
                        style: DbType.caption.copyWith(
                          color: c.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: DbSpace.x2),
                      Text('·', style: DbType.caption.copyWith(color: c.textFaint)),
                      const SizedBox(width: DbSpace.x2),
                      Text(
                        context.t('ui.min', {'v0': (lesson.estimatedTime).toString()}),
                        style: DbType.caption.copyWith(color: c.textMuted),
                      ),
                      if (lesson.isCheckpoint) ...[
                        const SizedBox(width: DbSpace.x2),
                        Text(
                          '· ${context.t('learning.type.checkpoint')}',
                          style: DbType.caption.copyWith(
                            color: c.warning,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (completed)
              Icon(LucideIcons.checkCircle, color: c.success, size: 22)
            else if (!locked)
              Icon(LucideIcons.chevronRight, color: c.textFaint, size: 22),
          ],
        ),
      ),
    );
  }
}
