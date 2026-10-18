import '../../core/i18n/l10n.dart';
import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import '../../theme/daybook_theme.dart';

/// Shows current combo multiplier. Scales up with combo.
class ComboBadge extends StatefulWidget {
  const ComboBadge({super.key, required this.combo});
  final int combo;

  @override
  State<ComboBadge> createState() => _ComboBadgeState();
}

class _ComboBadgeState extends State<ComboBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _scale = Tween<double>(begin: 1.0, end: 1.25).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut),
    );
  }

  @override
  void didUpdateWidget(covariant ComboBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.combo != widget.combo && widget.combo >= 3) {
      _ctrl.forward().then((_) => _ctrl.reverse());
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.combo < 2) return const SizedBox.shrink();

    final multiplier = widget.combo >= 10
        ? 4
        : widget.combo >= 5
            ? 3
            : widget.combo >= 3
                ? 2
                : 1;

    final color = multiplier >= 3
        ? const Color(0xFFFF7675)
        : multiplier >= 2
            ? DaybookTracks.amber
            : DaybookTracks.amber.withValues(alpha: 0.75);

    return ScaleTransition(
      scale: _scale,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const EryduArt('flame', size: 20, fallback: '🔥'),
            const SizedBox(width: 5),
            Text(
              'x${widget.combo}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            if (multiplier > 1) ...[
              const SizedBox(width: 6),
              Text(
                context.t('ui.xp_dbafc9', {'v0': (multiplier).toString()}),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: color,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
