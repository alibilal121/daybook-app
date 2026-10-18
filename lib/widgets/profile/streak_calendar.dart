import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import '../../models/profile.dart';
import '../../theme/app_theme.dart';
import '../../core/i18n/l10n.dart';

class StreakCalendar extends StatelessWidget {
  final List<StreakDay> days;
  const StreakCalendar({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final activeDays = days.where((d) => d.active).length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.neutral200, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const EryduArt('flame', size: 26, fallback: '🔥'),
              const SizedBox(width: 8),
              Text(
                context.t('profile.streakCalendar'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: p.ink,
                ),
              ),
              const Spacer(),
              Text(
                context.t('adv.questsActive', {'n': (activeDays).toString()}),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Grid of 30 days (6 columns × 5 rows for compactness)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 10,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1,
            ),
            itemCount: days.length,
            itemBuilder: (context, i) {
              final d = days[i];
              return _DayCell(day: d, palette: p);
            },
          ),

          const SizedBox(height: 12),

          // Legend
          Row(
            children: [
              _legendDot(AppColors.neutral200, context.t('auto.inactive'), p),
              const SizedBox(width: 14),
              _legendDot(AppColors.green.withValues(alpha: 0.4), 'Light', p),
              const SizedBox(width: 14),
              _legendDot(AppColors.green, context.t('auto.strong'), p),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label, AppPalette p) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: p.slate,
          ),
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final StreakDay day;
  final AppPalette palette;

  const _DayCell({required this.day, required this.palette});

  @override
  Widget build(BuildContext context) {
    Color bg;
    if (!day.active) {
      bg = AppColors.neutral200;
    } else if (day.xp >= 50) {
      bg = AppColors.green;
    } else if (day.xp >= 20) {
      bg = AppColors.green.withValues(alpha: 0.7);
    } else {
      bg = AppColors.green.withValues(alpha: 0.4);
    }

    return Tooltip(
      message: context.t('ui.xp_a16a43', {'v0': (day.date).toString(), 'v1': (day.xp).toString()}),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}
