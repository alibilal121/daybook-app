import 'package:flutter/material.dart';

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

  static const _slate = Color(0xFF71717A);
  static const _line = Color(0xFFE4E4E7);
  static const _green = Color(0xFF10B981);
  static const _rose = Color(0xFFF43F5E);

  @override
  Widget build(BuildContext context) {
    final pct = percentage.clamp(0.0, 100.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        children: [
          // Close
          Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onClose,
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.close_rounded,
                  size: 22,
                  color: _slate,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Progress bar
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 18,
                child: Stack(
                  children: [
                    Container(color: _line),
                    FractionallySizedBox(
                      widthFactor: pct / 100,
                      child: Container(
                        decoration: const BoxDecoration(color: _green),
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
          const SizedBox(width: 14),

          // Hearts
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.favorite, size: 22, color: _rose),
              const SizedBox(width: 4),
              if (hasActiveSubscription)
                const Icon(Icons.all_inclusive, size: 20, color: _rose)
              else
                Text(
                  heartsMax != null ? '$hearts / $heartsMax' : '$hearts',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _rose,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
