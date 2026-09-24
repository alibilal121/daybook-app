import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/course.dart';
import '../../theme/daybook_theme.dart';
import '../../core/i18n/l10n.dart';

class CourseCard extends StatelessWidget {
  const CourseCard({
    super.key,
    required this.course,
    required this.onTap,
    this.onProgressTap,
  });
  final Course course;
  final VoidCallback onTap;
  final VoidCallback? onProgressTap;

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);
    final accent = DaybookTracks.learn;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        hoverColor: accent.withValues(alpha: 0.04),
        splashColor: accent.withValues(alpha: 0.08),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child:
                      Text(course.icon, style: const TextStyle(fontSize: 28)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.language.toUpperCase(),
                        style: DaybookText.dateLine(p.slate)),
                    const SizedBox(height: 4),
                    Text(
                      course.name,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      course.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 13, height: 1.35, color: p.slate),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        DaybookPill(
                          label: course.level,
                          color: accent,
                          icon: LucideIcons.signalHigh,
                        ),
                        const SizedBox(width: 8),
                        if (onProgressTap != null)
                          GestureDetector(
                            onTap: onProgressTap,
                            child: DaybookPill(
                              label: context.t('quests.progress'),
                              color: p.pine,
                              icon: LucideIcons.lineChart,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.chevronRight, color: p.slate, size: 24),
            ],
          ),
        ),
      ),
    );
  }
}
