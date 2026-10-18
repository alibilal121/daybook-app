part of 'dashboard_screen.dart';

// ═══════════════════════════════════════════════════════════════════════════
// _DashAppBar — mirrors React AppBar.jsx
// ═══════════════════════════════════════════════════════════════════════════

class _DashAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _DashAppBar({
    required this.palette,
    required this.title,
    required this.compact,
    this.showDateChip = false,
    this.titleFlag,
    this.onFlagTap,
    this.onTitleTap,
    this.transparent = false,
  });

  final _Palette palette;
  final String title;
  final bool compact;
  final bool showDateChip;

  /// True while a screen behind this bar wants it floating over a photo
  /// (currently: the profile tab, before scrolling past its cover) —
  /// no background/border, and every icon/label switches to white so it
  /// stays legible over an arbitrary photo instead of the normal palette.
  final bool transparent;

  /// Language flag shown before the title — e.g. the open course's flag
  /// on the '/learn' tab. Null shows a plain title, no flag.
  final String? titleFlag;
  final VoidCallback? onFlagTap;

  /// Makes the flag + title tappable (jumps to "browse all courses") when
  /// set, instead of a separate globe icon — keeps the bar uncluttered.
  /// Null leaves the title non-interactive.
  final VoidCallback? onTitleTap;

  static const double _baseHeight = 64;
  static const double _baseHeightCompact = 56;

  @override
  Size get preferredSize {
    // PreferredSizeWidget can't read context, so we rely on the MediaQuery
    // captured at build time via `_safeTop`. Scaffold asks for the size
    // once; the build then pads by the same amount.
    return const Size.fromHeight(_baseHeight);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    final baseHeight = compact ? _baseHeightCompact : _baseHeight;
    final iconColor = transparent ? Colors.white : palette.slate;
    final textColor = transparent ? Colors.white : palette.ink;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      // Total height = safe-area inset + base. The Container paints
      // its background under the status bar; content sits below.
      // No explicit height: Padding(top: topInset) + SizedBox(baseHeight)
      // naturally produces topInset + baseHeight. No 1px rounding.
      decoration: BoxDecoration(
        color: transparent ? Colors.transparent : palette.surface,
        border: transparent
            ? null
            : Border(bottom: BorderSide(color: palette.line, width: 1)),
      ),
      padding: EdgeInsets.only(top: topInset),
      child: SizedBox(
        height: baseHeight,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 28),
          child: Row(
            children: [
              if (compact) ...[
                Builder(
                  builder: (ctx) => Transform.translate(
                    offset: const Offset(-4, 0),
                    child: IconButton(
                      icon: const Icon(LucideIcons.menu, size: 22),
                      color: iconColor,
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                  ),
                ),
              ],
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: _TappableTitle(
                        onTap: onTitleTap,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (titleFlag != null && titleFlag!.isNotEmpty) ...[
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: onFlagTap,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child: Text(titleFlag!,
                                      style: const TextStyle(
                                          fontSize: 20, height: 1.0)),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: compact ? 18 : 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (showDateChip) ...[
                      const SizedBox(width: 10),
                      _DateChip(palette: palette),
                    ],
                  ],
                ),
              ),
              if (compact)
                IconButton(
                  icon: const Icon(LucideIcons.search, size: 20),
                  color: iconColor,
                  onPressed: () => Navigator.pushNamed(context, '/search'),
                ),
              NotificationBell(color: transparent ? Colors.white : null),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wraps the app-bar title in an InkWell when [onTap] is set, so the flag +
/// title itself is the "browse all courses" action — no separate icon
/// needed. Plain, non-interactive title when [onTap] is null.
class _TappableTitle extends StatelessWidget {
  const _TappableTitle({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: child,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Telegram-style (iOS 26 "Liquid Glass") bottom tab bar — v2
// with truly animated icons: the icon's own PARTS move (like Telegram's
// Lottie tab icons), not the whole icon being rotated/scaled.
//
// HOW TO APPLY (dashboard_screen.dart):
//   1. Add at the top:   import 'dart:math' as math;
//                        import 'package:flutter/physics.dart';
//   2. Delete the old `_MobileNav`, `_ChatTabIcon` (and `_AliveIcon` /
//      `_GlassRimPainter` if you pasted v1) and paste everything below.
//   3. In `_compactShell`, keep `extendBody: true,` on the Scaffold.
//
// Icons (each drawn part-by-part, outline when idle → filled when selected):
//   Home     calendar: rings jump one after another, body squashes,
//            a check mark draws itself inside
//   Learning book: two pages turn over, one after the other
//   School   cap: hops and tilts, the tassel swings like a pendulum
//   Chat     bubble: pops, three typing dots bounce in sequence
//   You      person: shoulders shrug, head hops and nods
//
// Interaction:
//   • Touch down → the icon under your finger squishes (anticipation)
//   • Release → its animation plays and the lens springs to it
//   • Drag along the bar → each icon comes alive as the lens passes over it,
//     with a haptic tick; outline→filled morphs smoothly with the lens
// ═══════════════════════════════════════════════════════════════════════════

class _MobileNav extends StatefulWidget {
  const _MobileNav({
    required this.palette,
    required this.currentRoute,
    required this.onSelect,
  });
  final _Palette palette;
  final String currentRoute;
  final ValueChanged<String> onSelect;

  @override
  State<_MobileNav> createState() => _MobileNavState();
}

class _MobileNavState extends State<_MobileNav> with TickerProviderStateMixin {
  static const double _barHeight = 62;
  static const double _lensInset = 4;

  /// Must stay in the same order as `_mobileTabs(context)`.
  static const _routes = [
    '/dashboard',
    '/learn',
    '/school',
    '/chat',
    '/profile'
  ];
  static const _glyphs = [
    _Glyph.calendar,
    _Glyph.book,
    _Glyph.cap,
    _Glyph.chat,
    _Glyph.person,
  ];
  static const _homeRoutes = [
    '/dashboard',
    '/body',
    '/ledger',
    '/work',
    '/widgets',
  ];

  static const _spring =
      SpringDescription(mass: 1, stiffness: 380, damping: 27);

  late final AnimationController _pos =
      AnimationController.unbounded(vsync: this);

  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
    reverseDuration: const Duration(milliseconds: 260),
  );

  /// One timeline per icon. 1.0 = resting pose, play with forward(from: 0).
  late final List<AnimationController> _iconCtrls = List.generate(
    _routes.length,
    (_) => AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
      value: 1,
    ),
  );

  bool _dragging = false;
  int _hover = 0;

  int? _indexFor(String route) {
    if (_homeRoutes.contains(route)) return 0;
    final i = _routes.indexOf(route);
    return i < 0 ? null : i;
  }

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  void initState() {
    super.initState();
    final i = _indexFor(widget.currentRoute) ?? 0;
    _pos.value = i.toDouble();
    _hover = i;
  }

  @override
  void didUpdateWidget(covariant _MobileNav old) {
    super.didUpdateWidget(old);
    final prev = _indexFor(old.currentRoute);
    final next = _indexFor(widget.currentRoute);
    if (next != null && next != prev && !_dragging) {
      _springTo(next.toDouble());
      _hover = next;
      if (!_iconCtrls[next].isAnimating) _playIcon(next);
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    _press.dispose();
    for (final c in _iconCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _springTo(double target, {double velocity = 0}) {
    if (_reduceMotion) {
      _pos.value = target;
      return;
    }
    _pos.animateWith(SpringSimulation(_spring, _pos.value, target, velocity));
  }

  void _playIcon(int i) {
    if (_reduceMotion) return;
    _iconCtrls[i].forward(from: 0);
  }

  void _activate(int i, {double velocity = 0}) {
    HapticFeedback.selectionClick();
    _springTo(i.toDouble(), velocity: velocity);
    _playIcon(i);
    setState(() => _hover = i);
    if (_indexFor(widget.currentRoute) != i) widget.onSelect(_routes[i]);
  }

  double _logicalDx(double dx, double width, bool rtl) => rtl ? width - dx : dx;

  int _indexAt(double dx, double width, bool rtl) {
    final tabW = width / _routes.length;
    return (_logicalDx(dx, width, rtl) / tabW)
        .floor()
        .clamp(0, _routes.length - 1);
  }

  void _dragTo(double dx, double width, bool rtl) {
    final tabW = width / _routes.length;
    final pos = (_logicalDx(dx, width, rtl) / tabW - 0.5)
        .clamp(0.0, (_routes.length - 1).toDouble());
    _pos.value = pos;
    final h = pos.round();
    if (h != _hover) {
      HapticFeedback.selectionClick();
      _playIcon(h); // icon comes alive as the lens passes over it
      setState(() => _hover = h);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final tabs = _mobileTabs(context);
    final active = _indexFor(widget.currentRoute);
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: SizedBox(
        height: _barHeight,
        child: LayoutBuilder(
          builder: (context, c) {
            final width = c.maxWidth;
            final tabW = width / tabs.length;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) {
                _press.forward();
                setState(
                    () => _hover = _indexAt(d.localPosition.dx, width, rtl));
              },
              onTapUp: (d) {
                _press.reverse();
                _activate(_indexAt(d.localPosition.dx, width, rtl));
              },
              onTapCancel: () => _press.reverse(),
              onHorizontalDragStart: (d) {
                _dragging = true;
                _pos.stop();
                _press.forward();
                _dragTo(d.localPosition.dx, width, rtl);
              },
              onHorizontalDragUpdate: (d) =>
                  _dragTo(d.localPosition.dx, width, rtl),
              onHorizontalDragEnd: (d) {
                _dragging = false;
                _press.reverse();
                final v = d.velocity.pixelsPerSecond.dx / tabW;
                final target = _pos.value.round();
                HapticFeedback.selectionClick();
                _springTo(target.toDouble(), velocity: rtl ? -v : v);
                setState(() => _hover = target);
                if (active != target) widget.onSelect(_routes[target]);
              },
              onHorizontalDragCancel: () {
                _dragging = false;
                _press.reverse();
                if (active != null) _springTo(active.toDouble());
              },
              child: AnimatedBuilder(
                animation: Listenable.merge([_pos, _press, ..._iconCtrls]),
                builder: (context, _) {
                  final pos = _pos.value;
                  final press = Curves.easeOut.transform(_press.value);

                  final vel = _dragging ? 0.0 : _pos.velocity.abs();
                  final stretch = (vel * 0.055).clamp(0.0, 0.38);

                  final baseW = tabW - _lensInset * 2;
                  final baseH = _barHeight - _lensInset * 2;
                  final lensW = baseW * (1 + stretch + 0.10 * press);
                  final lensH = baseH * (1 - stretch * 0.22 + 0.14 * press);
                  final logicalCx = (pos + 0.5) * tabW;
                  final cx = rtl ? width - logicalCx : logicalCx;
                  final showLens = active != null || _dragging;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Floating shadow
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(_barHeight / 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                      alpha: p.isDark ? 0.40 : 0.10),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Frosted glass
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(_barHeight / 2),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    p.surface.withValues(
                                        alpha: p.isDark ? 0.58 : 0.66),
                                    p.surface.withValues(
                                        alpha: p.isDark ? 0.70 : 0.80),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Glass rim light
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _GlassRimPainter(
                                isDark: p.isDark, line: p.line),
                          ),
                        ),
                      ),

                      // Lens
                      Positioned(
                        left: cx - lensW / 2,
                        top: (_barHeight - lensH) / 2,
                        width: lensW,
                        height: lensH,
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: showLens ? 1 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(lensH / 2),
                                color: Color.lerp(
                                  p.ink.withValues(
                                      alpha: p.isDark ? 0.11 : 0.065),
                                  Colors.white.withValues(
                                      alpha: p.isDark ? 0.16 : 0.60),
                                  press,
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(
                                      alpha: (p.isDark ? 0.06 : 0.0) +
                                          0.35 * press),
                                  width: 0.8,
                                ),
                                boxShadow: press > 0
                                    ? [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.10 * press),
                                          blurRadius: 14,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Tabs
                      Positioned.fill(
                        child: Row(
                          children: List.generate(tabs.length, (i) {
                            final tab = tabs[i];
                            final cover = showLens
                                ? (1 - (pos - i).abs()).clamp(0.0, 1.0)
                                : 0.0;
                            final color =
                                Color.lerp(p.slate, p.primary, cover)!;

                            Widget icon = _TabGlyph(
                              glyph: _glyphs[i],
                              t: _iconCtrls[i].value,
                              fill: Curves.easeInOut.transform(cover),
                              press: i == _hover ? press : 0,
                              color: color,
                              cutout: p.surface,
                            );
                            if (tab.route == '/chat') {
                              icon = _ChatTabIcon(child: icon);
                            }

                            return Expanded(
                              child: Semantics(
                                selected: i == active,
                                button: true,
                                label: tab.label,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    icon,
                                    const SizedBox(height: 2),
                                    Text(
                                      tab.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        height: 1.1,
                                        letterSpacing: 0.1,
                                        fontWeight: cover > 0.5
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
