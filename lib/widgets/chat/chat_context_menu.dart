import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../db/db.dart';

/// A floating preview and a separately scrollable action card. The preview
/// never creates a thread screen, so peeking cannot emit read receipts.
Future<void> showChatContextMenu({
  required BuildContext context,
  required WidgetBuilder previewBuilder,
  required WidgetBuilder menuBuilder,
  WidgetBuilder? reactionsBuilder,
  Rect? anchor,
  bool alignEnd = false,
  double previewExtent = 300,
  double preferredWidth = 320,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: .45),
    transitionDuration: DbMotion.base,
    pageBuilder: (ctx, animation, secondaryAnimation) => Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(DbSpace.x3),
            child: LayoutBuilder(builder: (context, constraints) {
              // Keep both cards visible near the selected row, including on
              // short screens. Long action menus scroll independently.
              final top = anchor == null
                  ? 0.0
                  : (anchor.top - MediaQuery.paddingOf(context).top - 48)
                      .clamp(0.0, math.max(0.0, constraints.maxHeight - 600));
              return Padding(
                padding: EdgeInsets.only(top: top.toDouble()),
                child: Align(
                  alignment: alignEnd
                      ? AlignmentDirectional.topEnd
                      : AlignmentDirectional.topStart,
                  child: ChatContextPanel(
                    preview: previewBuilder(ctx),
                    previewExtent: previewExtent,
                    preferredWidth: preferredWidth,
                    menu: menuBuilder(ctx),
                    reactions: reactionsBuilder?.call(ctx),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    ),
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: DbMotion.easeOut),
      child: ScaleTransition(
        scale: Tween<double>(begin: .96, end: 1).animate(animation),
        child: child,
      ),
    ),
  );
}

class ChatContextPanel extends StatelessWidget {
  const ChatContextPanel({
    super.key,
    required this.preview,
    required this.menu,
    this.reactions,
    this.previewExtent = 300,
    this.preferredWidth = 320,
  });

  final Widget preview;
  final Widget menu;
  final Widget? reactions;
  final double previewExtent;
  final double preferredWidth;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return LayoutBuilder(builder: (context, constraints) {
      final height = constraints.maxHeight;
      final previewHeight = math.min(previewExtent, height * .42);
      final reactionHeight = reactions == null ? 0.0 : 62.0;
      final menuHeight =
          math.max(0.0, height - previewHeight - reactionHeight - DbSpace.x3);
      return SizedBox(
        width: math.min(preferredWidth, constraints.maxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (reactions != null) ...[
              SizedBox(height: 52, child: reactions),
              const SizedBox(height: 10),
            ],
            ClipRRect(
              borderRadius: DbRadius.rXxl,
              child: SizedBox(height: previewHeight, child: preview),
            ),
            const SizedBox(height: DbSpace.x3),
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: menuHeight),
                child: Material(
                  color: c.surface,
                  borderRadius: DbRadius.rXl,
                  clipBehavior: Clip.antiAlias,
                  elevation: 12,
                  shadowColor: Colors.black26,
                  child: SingleChildScrollView(child: menu),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
