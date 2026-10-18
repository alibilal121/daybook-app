part of 'dashboard_screen.dart';

class _DrawerGroup extends StatefulWidget {
  const _DrawerGroup({
    required this.palette,
    required this.group,
    required this.open,
    required this.isActive,
    required this.onToggle,
    required this.onTapItem,
    this.animate = true,
  });
  final _Palette palette;
  final _NavGroup group;
  final bool open;
  final bool animate;
  final bool Function(String route) isActive;
  final VoidCallback onToggle;
  final ValueChanged<String> onTapItem;

  @override
  State<_DrawerGroup> createState() => _DrawerGroupState();
}

class _DrawerGroupState extends State<_DrawerGroup>
    with TickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: widget.open ? 1 : 0,
  );

  late final AnimationController _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant _DrawerGroup old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) {
      if (!widget.animate) {
        _fill.value = widget.open ? 1 : 0;
        return;
      }
      widget.open ? _fill.forward() : _fill.reverse();
      final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (!reduce) _play.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    _play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final g = widget.group;
    final open = widget.open;
    final hasActive = g.items.any((i) => widget.isActive(i.route));
    final d = widget.animate ? 1 : 0;

    return AnimatedContainer(
      duration: Duration(milliseconds: 200 * d),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: open ? p.primary.withValues(alpha: 0.25) : p.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            label: g.label,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onToggle,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Row(
                    children: [
                      AnimatedBuilder(
                        animation: Listenable.merge([_fill, _play]),
                        builder: (_, __) {
                          final f = Curves.easeInOut.transform(_fill.value);
                          return _MenuGlyph(
                            kind: g.id,
                            fallback: g.icon,
                            t: _play.value,
                            fill: f,
                            color: Color.lerp(p.slate, p.primary, f)!,
                            cutout: p.surface,
                          );
                        },
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          g.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: p.ink,
                          ),
                        ),
                      ),
                      if (!open && hasActive) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: p.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      AnimatedRotation(
                        turns: open ? 0.5 : 0,
                        duration: Duration(milliseconds: 220 * d),
                        curve: Curves.easeOutCubic,
                        child: Icon(LucideIcons.chevronDown,
                            size: 18, color: p.slate),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: Duration(milliseconds: 240 * d),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: open
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Divider(height: 1, color: p.line),
                      const SizedBox(height: 4),
                      for (final item in g.items)
                        _DrawerItem(
                          palette: p,
                          icon: item.icon,
                          activeIcon: item.activeIcon,
                          label: item.label,
                          active: widget.isActive(item.route),
                          onTap: () => widget.onTapItem(item.route),
                        ),
                      const SizedBox(height: 4),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.palette,
    required this.icon,
    this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.tile = false,
  });
  final _Palette palette;
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool tile;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final row = Material(
      color: active ? p.primaryBg : Colors.transparent,
      borderRadius: BorderRadius.circular(tile ? 0 : 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(tile ? 0 : 12),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: tile ? 14 : 10,
            vertical: tile ? 12 : 9,
          ),
          child: Row(
            children: [
              SizedBox(
                width: tile ? 24 : 32,
                child: icon == LucideIcons.library
                    ? _MenuGlyph(
                        kind: 'library',
                        fallback: icon,
                        t: 1,
                        fill: active ? 1 : 0,
                        color: active ? p.primary : p.slate,
                        cutout: p.surface,
                      )
                    : Icon(
                        active ? (activeIcon ?? icon) : icon,
                        size: tile ? 22 : 19,
                        color: active ? p.primary : p.slate,
                      ),
              ),
              SizedBox(width: tile ? 14 : 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: tile ? 15 : 14.5,
                    fontWeight:
                        tile || active ? FontWeight.w700 : FontWeight.w600,
                    color: active ? p.primary : p.ink,
                  ),
                ),
              ),
              if (active)
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: p.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      selected: active,
      button: true,
      label: label,
      child: tile
          ? row
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              child: row,
            ),
    );
  }
}

class _MenuGlyph extends StatelessWidget {
  const _MenuGlyph({
    required this.kind,
    required this.fallback,
    required this.t,
    required this.fill,
    required this.color,
    required this.cutout,
  });
  final String kind;
  final IconData fallback;
  final double t;
  final double fill;
  final Color color;
  final Color cutout;

  static const _kinds = {
    'languages',
    'library',
    'school',
    'learning',
    'practice',
    'play',
    'progress',
    'life',
    'people',
  };

  @override
  Widget build(BuildContext context) {
    // Share the EXACT same vector painter as the bottom navigation tabs.
    if (kind == 'languages' || kind == 'learning' || kind == 'school') {
      return SizedBox(
        width: 24,
        height: 24,
        child: _TabGlyph(
          glyph: kind == 'school' ? _Glyph.cap : _Glyph.book,
          t: t,
          fill: fill,
          press: 0,
          color: color,
          cutout: cutout,
        ),
      );
    }
    if (!_kinds.contains(kind)) return Icon(fallback, size: 22, color: color);
    return SizedBox(
      width: 24,
      height: 24,
      child: CustomPaint(
        painter: _MenuGlyphPainter(
          kind: kind,
          t: t,
          fill: fill,
          color: color,
          cutout: cutout,
        ),
      ),
    );
  }
}

class _MenuGlyphPainter extends CustomPainter {
  _MenuGlyphPainter({
    required this.kind,
    required this.t,
    required this.fill,
    required this.color,
    required this.cutout,
  });
  final String kind;
  final double t;
  final double fill;
  final Color color;
  final Color cutout;

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);
  static double _arc(double t) => math.sin(math.pi * t);
  static double _damp(double t, [double cycles = 2.5]) =>
      math.sin(t * cycles * math.pi) * (1 - t);

  Paint _stroke(Color c, [double w = 1.8]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = c;
  Paint _paint(Color c) => Paint()
    ..style = PaintingStyle.fill
    ..color = c;

  Color get _body => color.withValues(alpha: color.a * fill);
  Color get _detail => Color.lerp(color, cutout, fill)!;

  static Path _partial(Path p, double f) {
    final out = Path();
    for (final m in p.computeMetrics()) {
      out.addPath(m.extractPath(0, m.length * f), Offset.zero);
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    switch (kind) {
      case 'languages':
      case 'library':
      case 'learning':
        _books(canvas);
        break;
      case 'school':
        _school(canvas);
        break;
      case 'practice':
        _dumbbell(canvas);
        break;
      case 'play':
        _gamepad(canvas);
        break;
      case 'progress':
        _trend(canvas);
        break;
      case 'life':
        _grid(canvas);
        break;
      case 'people':
        _people(canvas);
        break;
    }
  }

  void _books(Canvas c) {
    c.drawLine(
        const Offset(2.5, 21.2), const Offset(21.5, 21.2), _stroke(color));
    final books = [
      const Rect.fromLTRB(3.5, 5.5, 7.5, 20.5),
      const Rect.fromLTRB(8.5, 3.5, 12.5, 20.5),
      const Rect.fromLTRB(14.2, 6.0, 18.2, 20.5),
    ];
    for (var i = 0; i < books.length; i++) {
      final a = 0.08 + 0.14 * i;
      final hop = -2.4 * _arc(_seg(t, a, a + 0.38));
      c.save();
      c.translate(0, hop);
      if (i == 2) {
        c.translate(14.2, 20.5);
        c.rotate(-0.28);
        c.translate(-14.2, -20.5);
      }
      final r = RRect.fromRectAndRadius(books[i], const Radius.circular(1.2));
      c.drawRRect(r, _paint(_body));
      c.drawRRect(r, _stroke(color));
      final y = books[i].top + 3;
      c.drawLine(Offset(books[i].left + 1.2, y),
          Offset(books[i].right - 1.2, y), _stroke(_detail, 1.4));
      c.restore();
    }
  }

  void _school(Canvas c) {
    // An animated mortarboard: the cap rises as the group expands.
    final rise = -2.1 * _arc(_seg(t, 0.0, 0.65));
    c.save();
    c.translate(0, rise);
    final cap = Path()
      ..moveTo(2, 9)
      ..lineTo(12, 4)
      ..lineTo(22, 9)
      ..lineTo(12, 14)
      ..close();
    c.drawPath(cap, _paint(_body));
    c.drawPath(cap, _stroke(color, 1.6));
    c.drawPath(
        Path()
          ..moveTo(6, 12)
          ..lineTo(6, 17)
          ..quadraticBezierTo(12, 21.5, 18, 17)
          ..lineTo(18, 12),
        _stroke(color, 1.6));
    c.drawLine(const Offset(21, 10), const Offset(21, 17), _stroke(color, 1.5));
    c.drawCircle(const Offset(21, 18.4), 1.35 + 0.35 * _arc(_seg(t, 0.3, 0.8)),
        _paint(color));
    c.restore();
  }

  void _dumbbell(Canvas c) {
    final lift = _arc(_seg(t, 0.0, 0.55));
    final wob = _damp(_seg(t, 0.25, 1.0), 2);
    c.save();
    c.translate(12, 12);
    c.translate(0, -3.2 * lift);
    c.rotate(0.2 * wob);
    c.translate(-12, -12);
    c.drawLine(const Offset(7, 12), const Offset(17, 12), _stroke(color, 2.2));
    for (final r in const [
      Rect.fromLTRB(4, 7, 7.2, 17),
      Rect.fromLTRB(16.8, 7, 20, 17),
      Rect.fromLTRB(1.8, 9.5, 4, 14.5),
      Rect.fromLTRB(20, 9.5, 22.2, 14.5),
    ]) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(1.2));
      c.drawRRect(rr, _paint(_body));
      c.drawRRect(rr, _stroke(color));
    }
    c.restore();
  }

  void _gamepad(Canvas c) {
    final wig = _damp(_seg(t, 0.0, 0.8), 2.5);
    c.save();
    c.translate(12, 13);
    c.rotate(0.12 * wig);
    c.translate(-12, -13);
    final body = RRect.fromRectAndRadius(
        const Rect.fromLTRB(2.5, 7.5, 21.5, 18.5), const Radius.circular(5));
    c.drawRRect(body, _paint(_body));
    c.drawRRect(body, _stroke(color));
    c.drawLine(const Offset(6, 13), const Offset(10, 13), _stroke(_detail));
    c.drawLine(const Offset(8, 11), const Offset(8, 15), _stroke(_detail));
    final b1 = 1 - 0.55 * _arc(_seg(t, 0.15, 0.4));
    final b2 = 1 - 0.55 * _arc(_seg(t, 0.35, 0.6));
    c.drawCircle(const Offset(15.5, 11.8), 1.25 * b1, _paint(_detail));
    c.drawCircle(const Offset(18.2, 14.3), 1.25 * b2, _paint(_detail));
    c.restore();
  }

  void _trend(Canvas c) {
    final line = Path()
      ..moveTo(3, 17)
      ..lineTo(9, 11)
      ..lineTo(13, 15)
      ..lineTo(21, 7);
    final area = Path.from(line)
      ..lineTo(21, 21)
      ..lineTo(3, 21)
      ..close();
    c.drawPath(area, _paint(color.withValues(alpha: color.a * 0.18 * fill)));
    final drawn = Curves.easeOutCubic.transform(_seg(t, 0.0, 0.6));
    c.drawPath(_partial(line, drawn), _stroke(color, 2));
    if (drawn > 0.95) {
      final pop = 1 + 0.35 * _arc(_seg(t, 0.6, 0.9));
      c.save();
      c.translate(21, 7);
      c.scale(pop, pop);
      c.translate(-21, -7);
      c.drawPath(
        Path()
          ..moveTo(16, 7)
          ..lineTo(21, 7)
          ..lineTo(21, 12),
        _stroke(color, 2),
      );
      c.restore();
    }
  }

  void _grid(Canvas c) {
    const rects = [
      Rect.fromLTRB(3, 3, 10.5, 10.5),
      Rect.fromLTRB(13.5, 3, 21, 10.5),
      Rect.fromLTRB(13.5, 13.5, 21, 21),
      Rect.fromLTRB(3, 13.5, 10.5, 21),
    ];
    for (var i = 0; i < rects.length; i++) {
      final a = 0.08 + 0.12 * i;
      final pop = 1 + 0.2 * _arc(_seg(t, a, a + 0.35));
      final r = rects[i];
      c.save();
      c.translate(r.center.dx, r.center.dy);
      c.scale(pop, pop);
      c.translate(-r.center.dx, -r.center.dy);
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(2));
      c.drawRRect(rr, _paint(_body));
      c.drawRRect(rr, _stroke(color));
      c.restore();
    }
  }

  void _people(Canvas c) {
    final hopBack = -1.8 * _arc(_seg(t, 0.25, 0.65));
    c.save();
    c.translate(0, hopBack);
    final backShoulders = Path()
      ..moveTo(13, 19.5)
      ..cubicTo(13.6, 15.8, 15.1, 14.3, 17, 14.3)
      ..cubicTo(18.9, 14.3, 20.4, 15.8, 21, 19.5);
    c.drawPath(Path.from(backShoulders)..close(), _paint(_body));
    c.drawPath(backShoulders, _stroke(color));
    c.drawCircle(const Offset(17, 8.6), 2.6, _paint(_body));
    c.drawCircle(const Offset(17, 8.6), 2.6, _stroke(color));
    c.restore();

    final hopFront = -2.2 * _arc(_seg(t, 0.0, 0.4));
    final frontFill = Color.lerp(cutout, color, fill)!;
    c.save();
    c.translate(0, hopFront);
    final frontShoulders = Path()
      ..moveTo(3, 20.5)
      ..cubicTo(3.7, 16, 6, 14, 9, 14)
      ..cubicTo(12, 14, 14.3, 16, 15, 20.5);
    c.drawPath(Path.from(frontShoulders)..close(), _paint(frontFill));
    c.drawPath(frontShoulders, _stroke(_detail.withValues(alpha: 1)));
    c.drawCircle(const Offset(9, 8.4), 3.2, _paint(frontFill));
    c.drawCircle(const Offset(9, 8.4), 3.2, _stroke(_detail));
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _MenuGlyphPainter o) =>
      o.t != t ||
      o.fill != fill ||
      o.color != color ||
      o.cutout != cutout ||
      o.kind != kind;
}
