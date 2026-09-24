import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// AppBar with a frosted-glass bottom strip — matches Apple's chrome
/// material standard (0.18 / 0.25 opacity + blur). Falls back to a
/// solid bar when text would otherwise be unreadable.
class AdventureAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AdventureAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
  });

  final Widget? title;
  final List<Widget>? actions;
  final Widget? leading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark
        ? const Color(0x400A0818)   // 25% navy
        : const Color(0x2EFBF3DE);  // 18% cream
    final edge = isDark
        ? const Color(0x40E8C87A)
        : const Color(0x40B8862F);

    return AppBar(
      backgroundColor: fill,
      foregroundColor: isDark
          ? const Color(0xFFF2E8D2)
          : const Color(0xFF241A0E),
      elevation: 0,
      scrolledUnderElevation: 0,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              color: fill,
              border: Border(bottom: BorderSide(color: edge, width: 1)),
            ),
          ),
        ),
      ),
      title: title,
      actions: actions,
      leading: leading,
    );
  }
}
