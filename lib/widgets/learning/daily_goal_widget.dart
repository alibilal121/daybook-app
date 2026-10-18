import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/daily_goal.dart';
import '../../theme/daybook_theme.dart';
import '../../core/i18n/l10n.dart';

class DailyGoalWidget extends StatelessWidget {
  const DailyGoalWidget({super.key, required this.goal});
  final DailyGoal goal;

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);
    final accent = goal.isComplete ? p.pine : DaybookTracks.amber;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: goal.isComplete ? p.pine.withValues(alpha: 0.4) : p.line,
          width: goal.isComplete ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(context.t('tab.today').toUpperCase(), style: DaybookText.dateLine(p.slate)),
              const Spacer(),
              if (goal.isComplete)
                DaybookPill(
                  label: context.t('common.done'),
                  color: p.pine,
                  icon: LucideIcons.checkCircle,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            goal.isComplete ? context.t('ui.daily_goal_complete') : context.t('game.dailyGoal'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 14),

          // XP row
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.t('game.xpEarned'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: p.slate,
                  ),
                ),
              ),
              Text(
                '${goal.currentXp} / ${goal.targetXp}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: p.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DaybookProgressBar(
            value: goal.xpProgress,
            color: accent,
            height: 6,
          ),

          const SizedBox(height: 14),

          // Lessons row
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: DaybookTracks.learn,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.t('auto.lessons_done'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: p.slate,
                  ),
                ),
              ),
              Text(
                '${goal.currentLessons} / ${goal.targetLessons}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: p.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DaybookProgressBar(
            value: goal.lessonProgress,
            color: DaybookTracks.learn,
            height: 6,
          ),
        ],
      ),
    );
  }
}
