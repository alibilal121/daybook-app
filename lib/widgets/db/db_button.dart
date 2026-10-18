import 'package:flutter/material.dart';
import 'db_shimmer_loading.dart';
import '../../theme/tokens.dart';

enum DbButtonVariant { primary, secondary, ghost, danger }

enum DbButtonSize { sm, md, lg }

class DbButton extends StatelessWidget {
  const DbButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = DbButtonVariant.primary,
    this.size = DbButtonSize.md,
    this.loading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final DbButtonVariant variant;
  final DbButtonSize size;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final disabled = onPressed == null || loading;

    late Color bg;
    late Color fg;
    BorderSide? side;
    switch (variant) {
      case DbButtonVariant.primary:
        bg = c.primary;
        fg = c.primaryFg;
        break;
      case DbButtonVariant.secondary:
        bg = c.surfaceAlt;
        fg = c.text;
        side = BorderSide(color: c.borderStrong, width: 1.2);
        break;
      case DbButtonVariant.ghost:
        bg = Colors.transparent;
        fg = c.primary;
        break;
      case DbButtonVariant.danger:
        bg = c.danger;
        fg = Theme.of(context).colorScheme.onError;
        break;
    }

    double h;
    EdgeInsets pad;
    double iconSize;
    switch (size) {
      case DbButtonSize.sm:
        h = 36;
        pad = const EdgeInsets.symmetric(horizontal: DbSpace.x3);
        iconSize = 16;
        break;
      case DbButtonSize.md:
        h = 44;
        pad = const EdgeInsets.symmetric(horizontal: DbSpace.x5);
        iconSize = 18;
        break;
      case DbButtonSize.lg:
        h = 52;
        pad = const EdgeInsets.symmetric(horizontal: DbSpace.x6);
        iconSize = 20;
        break;
    }

    final content = loading
        ? SizedBox(
            width: iconSize,
            height: iconSize,
            child: const DbInlineShimmer(width: 48, height: 14),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: iconSize, color: fg),
                const SizedBox(width: DbSpace.x2),
              ],
              Flexible(
                child: Text(
                  label,
                  style: DbType.button.copyWith(
                      color: fg, fontSize: size == DbButtonSize.sm ? 13 : 14),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    return SizedBox(
      width: expand ? double.infinity : null,
      height: h * MediaQuery.textScalerOf(context).scale(14) / 14,
      child: Material(
        color: disabled ? c.borderStrong : bg,
        shape: RoundedRectangleBorder(
          borderRadius: DbRadius.rLg,
          side: side ?? BorderSide.none,
        ),
        child: InkWell(
          borderRadius: DbRadius.rLg,
          onTap: disabled ? null : onPressed,
          child: Padding(
            padding: pad,
            child: Center(child: content),
          ),
        ),
      ),
    );
  }
}
