import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/learn_path.dart';
import '../../core/i18n/l10n.dart';
import '../db/db.dart';
import 'lesson_button.dart';
import '../../core/rewards/rewards_service.dart';

class UnitSection extends StatelessWidget {
  final PathUnit unit;
  final int unitIndex;
  final PathProgress progress;
  final String? activeLessonId;
  final void Function(PathLesson lesson)? onLessonTap;

  const UnitSection({
    super.key,
    required this.unit,
    required this.unitIndex,
    required this.progress,
    this.activeLessonId,
    this.onLessonTap,
  });

  @override
  Widget build(BuildContext context) {
    final isFirstUnit = unitIndex == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: isFirstUnit ? 8 : 40),

        // Unit banner with guidebook
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _UnitBanner(
            unitId: unit.id,
            title: unit.title,
            description: unit.description,
            unitNumber: unit.orderNumber,
          ),
        ),

        const SizedBox(height: 24),

        // Winding path of lesson nodes
        ...(() {
          // React UnitPath.jsx logic:
          //   current = first lesson where (!completed && unlocked !== false)
          int currentIdx = -1;
          for (var k = 0; k < unit.lessons.length; k++) {
            final l = unit.lessons[k];
            if (!l.completed && l.unlocked) {
              currentIdx = k;
              break;
            }
          }

          return unit.lessons.asMap().entries.map((entry) {
            final i = entry.key;
            final lesson = entry.value;

            final locked = !lesson.unlocked;
            final current = i == currentIdx;
            // React: isCompleted = !current && !locked
            final isCompleted = !current && !locked;

            return LessonButton(
              key: ValueKey(lesson.id),
              index: i,
              totalCount: unit.lessons.length,
              completed: isCompleted,
              current: current,
              locked: locked,
              percentage: current ? (i / unit.lessons.length) * 100 : 100,
              onTap: () {
                if (locked) return;
                if (isCompleted) {
                  _showLessonOptions(context, lesson);
                } else {
                  onLessonTap?.call(lesson);
                }
              },
            );
          });
        })(),

        const SizedBox(height: 24),
      ],
    );
  }

  void _showLessonOptions(BuildContext context, PathLesson lesson) {
    final c = DbColors.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                lesson.title,
                style: DbType.heading.copyWith(color: c.text, fontSize: 20),
              ),
              const SizedBox(height: 6),
              Text(
                context.t('auto.choose_how_you_want_to_practice'),
                style: DbType.body.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: 20),
              _OptionRow(
                icon: LucideIcons.rotateCcw,
                title: context.t('nav.review'),
                subtitle:
                    context.t('ui.repeat_this_lesson_xp', {'v0': (RewardsService.instance.get('lesson_complete', lesson.xpReward)).toString()}),
                color: c.info,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/exercise', arguments: {
                    'lessonId': lesson.id,
                    'lessonTitle': lesson.title,
                    'unitTitle': '',
                  });
                },
              ),
              const SizedBox(height: 10),
              _OptionRow(
                icon: LucideIcons.trophy,
                title: context.t('game.legendary'),
                subtitle: context.t('auto.perfect_score_for_gold_40_xp'),
                color: c.warning,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/exercise', arguments: {
                    'lessonId': lesson.id,
                    'lessonTitle': lesson.title,
                    'unitTitle': '',
                    'legendary': true,
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Green unit banner ──────────────────────────────
class _UnitBanner extends StatelessWidget {
  final String unitId;
  final String title;
  final String description;
  final int unitNumber;

  const _UnitBanner({
    required this.unitId,
    required this.title,
    required this.description,
    required this.unitNumber,
  });

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: c.primary,
        borderRadius: DbRadius.rXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t('stories.unit', {'n': (unitNumber).toString()}),
            style: DbType.label.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: DbType.heading.copyWith(color: Colors.white, height: 1.15),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              description,
              style: DbType.body.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
                height: 1.3,
              ),
            ),
          ],
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => Navigator.pushNamed(
              context,
              '/guidebook',
              arguments: {'unitId': unitId, 'unitTitle': title},
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: DbRadius.rMd,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const EryduArt('book_open', size: 23, fallback: '📖'),
                  const SizedBox(width: 6),
                  Text(
                    context.t('learn.guidebook').toUpperCase(),
                    style: DbType.label.copyWith(color: c.primary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bottom sheet option row ────────────────────────
class _OptionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _OptionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      onTap: onTap,
      borderColor: color.withValues(alpha: 0.3),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: DbRadius.rLg,
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: DbSpace.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title,
                    style:
                        DbType.titleLg.copyWith(color: c.text, fontSize: 16)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: DbType.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, color: color),
        ],
      ),
    );
  }
}
