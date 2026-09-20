import 'package:flutter/material.dart';
import '../../theme/tokens.dart';

class DbPill extends StatelessWidget {
  const DbPill({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.filled = false,
    this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final bool filled;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final accent = color ?? c.primary;

    final bg = filled || selected ? accent : accent.withValues(alpha: 0.10);
    final fg = filled || selected ? Colors.white : accent;

    final content = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DbSpace.x3, vertical: DbSpace.x2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: DbRadius.rPill,
        border: filled || selected
            ? null
            : Border.all(color: accent.withValues(alpha: 0.30), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: DbSpace.x1 + 2),
          ],
          Text(
            label,
            style: DbType.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: DbRadius.rPill,
      child: InkWell(
        borderRadius: DbRadius.rPill,
        onTap: onTap,
        child: content,
      ),
    );
  }
}
