import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/tokens.dart';

/// Top bar for the lesson screen.
/// Matches React components/lesson/LessonHeader.jsx 1:1.
class LessonHeader extends StatelessWidget {
  const LessonHeader({
    super.key,
    required this.hearts,
    required this.percentage,
    required this.onClose,
    this.heartsMax,
    this.hasActiveSubscription = false,
  });

  final int hearts;
  final int? heartsMax;
  final double percentage; // 0..100
  final VoidCallback onClose;
  final bool hasActiveSubscription;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final pct = percentage.clamp(0.0, 100.0);

    return Padding(
      padding: const EdgeInsets.all(DbSpace.x4),
      child: Row(
        children: [
          // Close
          Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onClose,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(LucideIcons.x, size: 22, color: c.textMuted),
              ),
            ),
          ),
          const SizedBox(width: DbSpace.x3 + 2),

          // Progress bar
          Expanded(
            child: ClipRRect(
              borderRadius: DbRadius.rMd,
              child: SizedBox(
                height: 18,
                child: Stack(
                  children: [
                    Container(color: c.surfaceAlt),
                    FractionallySizedBox(
                      widthFactor: pct / 100,
                      child: Container(
                        decoration: BoxDecoration(color: c.primary),
                        alignment: Alignment.topCenter,
                        child: FractionallySizedBox(
                          heightFactor: 0.33,
                          child: Container(
                            color: Colors.white.withValues(alpha: 0.30),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: DbSpace.x3 + 2),

          // Hearts
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const EryduArt('heart', size: 24, fallback: '❤️'),
              const SizedBox(width: 4),
              if (hasActiveSubscription)
                Icon(LucideIcons.infinity, size: 20, color: c.danger)
              else
                Text(
                  heartsMax != null ? '$hearts / $heartsMax' : '$hearts',
                  style: DbType.title.copyWith(color: c.danger, fontSize: 17),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
