import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/tokens.dart';

enum DuoButtonVariant {
  default_,
  primary,
  primaryOutline,
  secondary,
  secondaryOutline,
  danger,
  dangerOutline,
  super_,
  locked,
  ghost,
  sidebar,
  sidebarOutline,
}

enum DuoButtonSize { sm, md, lg, icon, rounded }

class DuoButton extends StatefulWidget {
  const DuoButton({
    super.key,
    this.label,
    this.child,
    this.icon,
    required this.onPressed,
    this.variant = DuoButtonVariant.default_,
    this.size = DuoButtonSize.md,
    this.fullWidth = false,
  });
  final String? label;
  final Widget? child;
  final IconData? icon;
  final VoidCallback? onPressed;
  final DuoButtonVariant variant;
  final DuoButtonSize size;
  final bool fullWidth;

  @override
  State<DuoButton> createState() => _DuoButtonState();
}

class _DuoButtonState extends State<DuoButton> {
  bool _pressed = false;

  _ButtonStyle _styleFor(DuoButtonVariant v) {
    final c = DbColors.of(context);
    final edge = Color.lerp(c.primary, c.text, .18)!;
    switch (v) {
      case DuoButtonVariant.primary:
      case DuoButtonVariant.secondary:
      case DuoButtonVariant.super_:
        return _ButtonStyle(
            bg: c.primary, border: edge, text: c.primaryFg, bold: true);
      case DuoButtonVariant.primaryOutline:
      case DuoButtonVariant.secondaryOutline:
        return _ButtonStyle(
            bg: c.surface, border: c.borderStrong, text: c.primary);
      case DuoButtonVariant.danger:
        return _ButtonStyle(
            bg: c.danger,
            border: c.danger,
            text: Theme.of(context).colorScheme.onError,
            bold: true);
      case DuoButtonVariant.dangerOutline:
        return _ButtonStyle(
            bg: c.surface, border: c.borderStrong, text: c.danger);
      case DuoButtonVariant.locked:
        return _ButtonStyle(
            bg: c.surfaceAlt, border: c.border, text: c.textFaint);
      case DuoButtonVariant.ghost:
      case DuoButtonVariant.sidebar:
        return _ButtonStyle(
            bg: Colors.transparent,
            border: Colors.transparent,
            text: c.textMuted,
            noBorder: true);
      case DuoButtonVariant.sidebarOutline:
        return _ButtonStyle(
            bg: c.primarySubtle, border: c.borderStrong, text: c.primary);
      case DuoButtonVariant.default_:
        return _ButtonStyle(
            bg: c.surface, border: c.borderStrong, text: c.textMuted);
    }
  }

  _ButtonSize _sizeFor(DuoButtonSize s) {
    switch (s) {
      case DuoButtonSize.sm:
        return const _ButtonSize(h: 36, px: 12, fs: 12);
      case DuoButtonSize.lg:
        return const _ButtonSize(h: 50, px: 28, fs: 14);
      case DuoButtonSize.icon:
        return const _ButtonSize(h: 40, px: 0, fs: 14);
      case DuoButtonSize.rounded:
        return const _ButtonSize(h: 70, px: 0, fs: 14, radius: 999);
      case DuoButtonSize.md:
        return const _ButtonSize(h: 44, px: 16, fs: 13);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(
        widget.onPressed == null ? DuoButtonVariant.locked : widget.variant);
    final sizing = _sizeFor(widget.size);
    final bottomW = (_pressed && !style.noBorder) ? 2.0 : 4.0;
    final topW = style.noBorder ? 0.0 : 2.0;

    final content = widget.child ??
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: sizing.fs + 6, color: style.text),
              if (widget.label != null) const SizedBox(width: 8),
            ],
            if (widget.label != null)
              Flexible(
                  child: Text(
                widget.label!.toUpperCase(),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: sizing.fs,
                  fontWeight: style.bold ? FontWeight.w800 : FontWeight.w700,
                  letterSpacing: 0.6,
                  color: style.text,
                ),
              )),
          ],
        );

    return FocusableActionDetector(
        enabled: widget.onPressed != null,
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            widget.onPressed?.call();
            return null;
          }),
        },
        child: Semantics(
            button: true,
            enabled: widget.onPressed != null,
            child: GestureDetector(
              onTapDown: widget.onPressed != null
                  ? (_) => setState(() => _pressed = true)
                  : null,
              onTapUp: widget.onPressed != null
                  ? (_) {
                      setState(() => _pressed = false);
                      widget.onPressed!();
                    }
                  : null,
              onTapCancel: () => setState(() => _pressed = false),
              child: SizedBox(
                height: sizing.h *
                    MediaQuery.textScalerOf(context).scale(sizing.fs) /
                    sizing.fs,
                width: widget.fullWidth ? double.infinity : null,
                child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 60),
                  decoration: BoxDecoration(
                    color: style.bg,
                    borderRadius: BorderRadius.circular(sizing.radius),
                    border: style.noBorder
                        ? null
                        : Border(
                            top: BorderSide(color: style.border, width: topW),
                            left: BorderSide(color: style.border, width: topW),
                            right: BorderSide(color: style.border, width: topW),
                            bottom:
                                BorderSide(color: style.border, width: bottomW),
                          ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: sizing.px),
                    child: Center(child: content),
                  ),
                ),
              ),
            )));
  }
}

class _ButtonStyle {
  const _ButtonStyle({
    required this.bg,
    required this.border,
    required this.text,
    this.bold = false,
    this.noBorder = false,
  });
  final Color bg;
  final Color border;
  final Color text;
  final bool bold;
  final bool noBorder;
}

class _ButtonSize {
  const _ButtonSize({
    required this.h,
    required this.px,
    required this.fs,
    this.radius = 14,
  });
  final double h;
  final double px;
  final double fs;
  final double radius;
}
