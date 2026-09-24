import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/lesson.dart';
import '../../theme/daybook_theme.dart';
import '../../core/rewards/rewards_service.dart';
import '../../core/i18n/l10n.dart';

class LessonCard extends StatelessWidget {
  const LessonCard({
    super.key,
    required this.lesson,
    required this.onTap,
    this.completed = false,
    this.locked = false,
  });
  final Lesson lesson;
  final bool completed;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);
    final accent = completed
        ? p.pine
        : lesson.isCheckpoint
            ? DaybookTracks.amber
            : lesson.isStory
                ? DaybookTracks.violet
                : DaybookTracks.learn;

    final icon = lesson.isCheckpoint
        ? '🎯'
        : lesson.isStory
            ? '📖'
            : completed
                ? '✓'
                : '🎓';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: locked ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Opacity(
          opacity: locked ? 0.55 : 1.0,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: completed ? p.pine.withValues(alpha: 0.4) : p.line,
                width: completed ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      icon,
                      style: TextStyle(
                        fontSize: 18,
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Text(
                            '${RewardsService.instance.get('lesson_complete', lesson.xpReward)} XP',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: DaybookTracks.amber,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('·',
                              style: TextStyle(color: p.slate, fontSize: 11)),
                          const SizedBox(width: 8),
                          Text(
                            '~${lesson.estimatedTime} min',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: p.slate,
                            ),
                          ),
                          if (lesson.isCheckpoint) ...[
                            const SizedBox(width: 8),
                            Text(
                              context.t('auto.checkpoint'),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: DaybookTracks.amber,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (completed)
                  Icon(LucideIcons.checkCircle, color: p.pine, size: 22)
                else if (!locked)
                  Icon(LucideIcons.chevronRight, color: p.slate, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
