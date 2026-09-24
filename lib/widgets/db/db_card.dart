import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../theme/tokens.dart';

class DbCard extends StatelessWidget {
  const DbCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(DbSpace.x4),
    this.onTap,
    this.radius = DbRadius.xl,
    this.color,
    this.borderColor,
    this.glass = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;
  final Color? borderColor;

  /// Frosted adventure panel. Cream 90% in light, navy 82% in dark.
  /// Content reads clean, sky tint reads through, and the ornament and
  /// clouds stay visible as a soft blur behind the card.
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Industry standard for content glass: ~45% light / ~55% dark.
    // Blur + border do the readability work, not the fill.
    final glassFill = isDark
        ? const Color(0x8C0A0818)   // 55% navy
        : const Color(0x73FBF3DE);  // 45% cream
    final glassEdge = isDark
        ? const Color(0x59E8C87A)   // gold 35%
        : const Color(0x59B8862F);

    final fill = color ?? (glass ? glassFill : c.surface);
    final edge = borderColor ?? (glass ? glassEdge : c.border);

    Widget body = Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: edge, width: 1),
        boxShadow: glass
            ? [
                BoxShadow(
                  color: isDark
                      ? const Color(0x66000000)
                      : const Color(0x1F6E481C),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      padding: padding,
      child: child,
    );

    if (glass) {
      body = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: body,
        ),
      );
    }

    if (onTap == null) return body;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: body,
      ),
    );
  }
}
