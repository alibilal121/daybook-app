import 'package:flutter/material.dart';
import '../../models/learn_path.dart';
import '../../theme/app_theme.dart';
import 'lesson_button.dart';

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
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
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
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: AppColors.neutral700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose how you want to practice',
                style: AppText.body(AppColors.neutral500),
              ),
              const SizedBox(height: 20),
              _OptionRow(
                icon: '🔁',
                title: 'Review',
                subtitle: 'Repeat this lesson · ${lesson.xpReward} XP',
                color: AppColors.sky,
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
                icon: '🏆',
                title: 'Legendary',
                subtitle: 'Perfect score for gold · 40 XP',
                color: AppColors.amber,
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
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: AppColors.green,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'UNIT $unitNumber',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.0,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: Colors.white,
              height: 1.15,
            ),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              description,
              style: TextStyle(
                fontSize: 14,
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
                borderRadius: BorderRadius.circular(12),
                border: Border(
                  top: BorderSide(color: AppColors.neutral200, width: 2),
                  left: BorderSide(color: AppColors.neutral200, width: 2),
                  right: BorderSide(color: AppColors.neutral200, width: 2),
                  bottom: BorderSide(color: AppColors.neutral200, width: 4),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.menu_book_rounded,
                      size: 16, color: AppColors.green),
                  SizedBox(width: 6),
                  Text(
                    'GUIDEBOOK',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: AppColors.green,
                    ),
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
  final String icon;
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border(
            top: BorderSide(color: color, width: 2),
            left: BorderSide(color: color, width: 2),
            right: BorderSide(color: color, width: 2),
            bottom: BorderSide(color: color, width: 4),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                  child: Text(icon, style: const TextStyle(fontSize: 22))),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: AppColors.neutral700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.neutral500),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color),
          ],
        ),
      ),
    );
  }
}
