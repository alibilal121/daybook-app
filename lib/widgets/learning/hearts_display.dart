import '../../core/i18n/l10n.dart';
import 'package:flutter/material.dart';
import '../brand/erydu_icons.dart';

/// Compact decorative heart row that follows the admin-configured maximum.
///
/// Shows each heart for normal caps (including 10) without horizontal
/// overflow; at unusually high caps a numeric summary avoids hundreds of
/// tiny assets overwhelming the layout.
class HeartsDisplay extends StatelessWidget {
  const HeartsDisplay({
    super.key,
    required this.hearts,
    this.maxHearts = 5,
    this.size = 18,
  });

  final int hearts;
  final int maxHearts;
  final double size;

  @override
  Widget build(BuildContext context) {
    final safeMax = maxHearts.clamp(0, 99);
    final visible = safeMax.clamp(0, 12);
    return Semantics(
      label: context.t('ui.of_hearts_remaining', {'v0': (hearts).toString(), 'v1': (maxHearts).toString()}),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 2,
        runSpacing: 4,
        children: [
          for (var i = 0; i < visible; i++)
            ExcludeSemantics(
              child: EryduArt(
                i < hearts ? 'heart' : 'heart_empty',
                size: size,
                fallback: i < hearts ? '❤️' : '♡',
              ),
            ),
          if (safeMax > visible)
            Text(
              '$hearts/$safeMax',
              style: TextStyle(
                fontSize: size * 0.70,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}
