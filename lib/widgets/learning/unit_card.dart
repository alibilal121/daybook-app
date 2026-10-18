import '../../core/i18n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/unit.dart';
import '../../theme/daybook_theme.dart';

class UnitCard extends StatelessWidget {
  const UnitCard({
    super.key,
    required this.unit,
    required this.onTap,
    this.completed = false,
    this.locked = false,
  });
  final Unit unit;
  final bool completed;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);
    final accent = completed
        ? p.pine
        : locked
            ? p.slate
            : DaybookTracks.learn;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: locked ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Opacity(
          opacity: locked ? 0.55 : 1.0,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: completed ? p.pine.withValues(alpha: 0.4) : p.line,
                width: completed ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      completed
                          ? '✓'
                          : locked
                              ? '🔒'
                              : '📖',
                      style: TextStyle(
                        fontSize: 20,
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.t('stories.unit', {'n': (unit.orderNumber).toString()}),
                          style: DaybookText.dateLine(p.slate)),
                      const SizedBox(height: 4),
                      Text(
                        unit.title,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: p.ink,
                        ),
                      ),
                      if (unit.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          unit.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: p.slate),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        context.t('admin.studio.wordsCount', {'n': (unit.vocabCount).toString()}),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: p.slate,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!locked)
                  Icon(LucideIcons.chevronRight, color: p.slate, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
