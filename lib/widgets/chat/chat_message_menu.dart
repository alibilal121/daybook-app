import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';

import '../brand/erydu_icons.dart';
import '../db/db.dart';

/// Owns one focused menu, so removing a message cannot leave its menu behind.
class ChatMessageMenuController {
  RawDialogRoute<void>? _route;
  NavigatorState? _navigator;

  Future<void> show({
    required BuildContext context,
    required Rect anchor,
    required WidgetBuilder messageBuilder,
    required WidgetBuilder reactionsBuilder,
    required WidgetBuilder actionsBuilder,
    required bool alignRight,
  }) async {
    if (_route != null) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    final direction = Directionality.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    Widget? page;
    final route = RawDialogRoute<void>(
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: .35),
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: reduceMotion ? Duration.zero : DbMotion.base,
      pageBuilder: (ctx, animation, secondary) => page ??= themes.wrap(
        Directionality(
          textDirection: direction,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  Navigator.pop(ctx),
            },
            child: Focus(
              autofocus: true,
              child: Stack(children: [
                Positioned.fill(
                    child: IgnorePointer(
                        child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: const SizedBox.expand(),
                ))),
                ChatMessageMenu(
                  anchor: anchor,
                  alignRight: alignRight,
                  animation: animation,
                  message: messageBuilder(ctx),
                  reactions: reactionsBuilder(ctx),
                  actions: actionsBuilder(ctx),
                  onDismiss: () => Navigator.pop(ctx),
                ),
              ]),
            ),
          ),
        ),
      ),
      transitionBuilder: (context, animation, secondary, child) => child,
    );
    _route = route;
    _navigator = navigator;
    try {
      await navigator.push(route);
      await route.completed;
    } finally {
      _route = null;
      _navigator = null;
    }
  }

  void dismiss() {
    final route = _route;
    final navigator = _navigator;
    if (route != null && navigator != null && route.isActive) {
      void close() {
        if (navigator.mounted && route.isActive) navigator.removeRoute(route);
      }

      if (WidgetsBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks) {
        WidgetsBinding.instance.addPostFrameCallback((_) => close());
      } else {
        close();
      }
    }
  }
}

/// A focused copy of the real message, with independently measured controls.
/// Message positions remain physical left/right in both Arabic and English.
class ChatMessageMenu extends StatelessWidget {
  const ChatMessageMenu({
    super.key,
    required this.anchor,
    required this.alignRight,
    required this.animation,
    required this.message,
    required this.reactions,
    required this.actions,
    required this.onDismiss,
  });

  static const messageKey = ValueKey('chat-focused-message');
  static const reactionsKey = ValueKey('chat-focused-reactions');
  static const actionsKey = ValueKey('chat-focused-actions');

  final Rect anchor;
  final bool alignRight;
  final Animation<double> animation;
  final Widget message;
  final Widget reactions;
  final Widget actions;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final media = MediaQuery.of(context);
    final textScale = media.textScaler.scale(14) / 14;
    final safe = EdgeInsets.fromLTRB(
      media.padding.left + 12,
      media.padding.top + 12,
      media.padding.right + 12,
      math.max(media.padding.bottom, media.viewInsets.bottom) + 12,
    );
    final surface = Material(
      key: actionsKey,
      color: c.surface,
      elevation: 10,
      shadowColor: Colors.black26,
      borderRadius: DbRadius.rLg,
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: actions,
      ),
    );
    final bar = SizedBox(key: reactionsKey, width: 332, child: reactions);
    if (textScale >= 2 || media.size.height < 400) {
      return Padding(
        padding: safe,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 400,
              maxHeight: math.max(0, media.size.height - safe.vertical),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              bar,
              const SizedBox(height: 8),
              Flexible(child: surface),
            ]),
          ),
        ),
      );
    }
    return CustomMultiChildLayout(
      delegate: _MessageMenuLayout(
          anchor: anchor, safe: safe, alignRight: alignRight),
      children: [
        LayoutId(
            id: 0,
            child: ScaleTransition(
              scale: Tween<double>(begin: .85, end: 1).animate(CurvedAnimation(
                  parent: animation, curve: Curves.easeOutCubic)),
              alignment:
                  alignRight ? Alignment.bottomRight : Alignment.bottomLeft,
              child: bar,
            )),
        LayoutId(
            id: 1,
            child: GestureDetector(
              key: messageKey,
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
              child: IgnorePointer(
                  child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 1, end: 1.03).animate(animation),
                  alignment:
                      alignRight ? Alignment.centerRight : Alignment.centerLeft,
                  child: message,
                ),
              )),
            )),
        LayoutId(
            id: 2,
            child: ScaleTransition(
              scale: Tween<double>(begin: .94, end: 1).animate(animation),
              alignment: alignRight ? Alignment.topRight : Alignment.topLeft,
              child: surface,
            )),
      ],
    );
  }
}

class _MessageMenuLayout extends MultiChildLayoutDelegate {
  _MessageMenuLayout({
    required this.anchor,
    required this.safe,
    required this.alignRight,
  });

  final Rect anchor;
  final EdgeInsets safe;
  final bool alignRight;

  @override
  void performLayout(Size size) {
    const gap = 8.0;
    final available = Size(
      math.max(0, size.width - safe.horizontal),
      math.max(0, size.height - safe.vertical),
    );
    final bar = layoutChild(
        0,
        BoxConstraints(
            maxWidth: available.width,
            maxHeight: math.min(64, available.height)));
    final menuBudget = math.max(0.0,
        math.min(available.height * .48, available.height - bar.height - 48));
    final menu = layoutChild(
        2,
        BoxConstraints(
            maxWidth: math.min(280, available.width), maxHeight: menuBudget));
    final messageWidth = math.min(anchor.width, available.width);
    final selected = layoutChild(
        1,
        BoxConstraints(
            minWidth: messageWidth,
            maxWidth: messageWidth,
            maxHeight: math.max(
                0, available.height - bar.height - menu.height - gap * 2)));
    final total = bar.height + selected.height + menu.height + gap * 2;
    final top = (anchor.top - bar.height - gap)
        .clamp(safe.top, math.max(safe.top, size.height - safe.bottom - total))
        .toDouble();

    double controlsX(double width) => (alignRight
            ? anchor.right - width
            : anchor.left)
        .clamp(safe.left, math.max(safe.left, size.width - safe.right - width))
        .toDouble();

    positionChild(0, Offset(controlsX(bar.width), top));
    positionChild(
        1,
        Offset(
          anchor.left
              .clamp(safe.left,
                  math.max(safe.left, size.width - safe.right - selected.width))
              .toDouble(),
          top + bar.height + gap,
        ));
    positionChild(
        2,
        Offset(controlsX(menu.width),
            top + bar.height + gap + selected.height + gap));
  }

  @override
  bool shouldRelayout(_MessageMenuLayout old) =>
      old.anchor != anchor || old.safe != safe || old.alignRight != alignRight;
}

class ChatQuickReactions extends StatefulWidget {
  const ChatQuickReactions({
    super.key,
    required this.values,
    required this.selected,
    required this.onSelected,
    required this.onMore,
    required this.moreLabel,
  });
  final List<String> values;
  final Set<String> selected;
  final ValueChanged<String> onSelected;
  final VoidCallback onMore;
  final String moreLabel;

  @override
  State<ChatQuickReactions> createState() => _ChatQuickReactionsState();
}

class _ChatQuickReactionsState extends State<ChatQuickReactions>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    Widget button(String label, Widget child, VoidCallback onTap,
            {bool selected = false}) =>
        Semantics(
          button: true,
          selected: selected,
          label: label,
          excludeSemantics: true,
          onTap: onTap,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 44,
              height: 48,
              alignment: Alignment.center,
              decoration: selected
                  ? BoxDecoration(
                      shape: BoxShape.circle, color: c.primarySubtle)
                  : null,
              child: child,
            ),
          ),
        );
    final items = [
      for (final emoji in widget.values)
        button(emoji, EryduEmoji(emoji, size: 32), () {
          HapticFeedback.selectionClick();
          widget.onSelected(emoji);
        }, selected: widget.selected.contains(emoji)),
      Tooltip(
          message: widget.moreLabel,
          child: button(widget.moreLabel,
              Icon(Icons.add, size: 24, color: c.textMuted), widget.onMore)),
    ];
    return FocusTraversalGroup(
        child: Material(
      color: c.surface,
      borderRadius: DbRadius.rPill,
      elevation: 8,
      shadowColor: Colors.black26,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < items.length; i++)
              AnimatedBuilder(
                animation: _entrance,
                child: items[i],
                builder: (context, child) {
                  final t =
                      ((_entrance.value - i * .055) / .65).clamp(0.0, 1.0);
                  final progress = Curves.easeOutBack.transform(t);
                  return Opacity(
                    opacity: t,
                    child: Transform.scale(
                        scale: .6 + progress * .4, child: child),
                  );
                },
              ),
          ]),
        ),
      ),
    ));
  }
}
