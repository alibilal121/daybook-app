part of 'dashboard_screen.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Animated vector tab icons
// ═══════════════════════════════════════════════════════════════════════════

enum _Glyph { calendar, book, cap, chat, person }

class _TabGlyph extends StatelessWidget {
  const _TabGlyph({
    required this.glyph,
    required this.t,
    required this.fill,
    required this.press,
    required this.color,
    required this.cutout,
  });

  final _Glyph glyph;

  /// Animation timeline, 0 → 1 (1 = resting pose).
  final double t;

  /// 0 = outline (idle), 1 = filled (selected).
  final double fill;

  /// 0 → 1 while the finger is down on this tab.
  final double press;

  final Color color;

  /// Colour used for details cut into a filled icon (the bar surface).
  final Color cutout;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 27,
      height: 27,
      child: CustomPaint(
        painter: _TabGlyphPainter(
          glyph: glyph,
          t: t,
          fill: fill,
          press: press,
          color: color,
          cutout: cutout,
        ),
      ),
    );
  }
}

class _TabGlyphPainter extends CustomPainter {
  _TabGlyphPainter({
    required this.glyph,
    required this.t,
    required this.fill,
    required this.press,
    required this.color,
    required this.cutout,
  });

  final _Glyph glyph;
  final double t;
  final double fill;
  final double press;
  final Color color;
  final Color cutout;

  // ── helpers ─────────────────────────────────────────────────────────
  static const double _w = 1.8;

  /// Progress of a sub-segment [a, b] of the timeline, clamped to 0..1.
  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  /// Decaying wobble that starts and ends at 0.
  static double _damp(double t, [double cycles = 2.5]) =>
      math.sin(t * cycles * math.pi) * (1 - t);

  /// Up-and-back arc 0 → 1 → 0.
  static double _arc(double t) => math.sin(math.pi * t);

  Paint _stroke(Color c, [double w = _w]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = c;

  Paint _fill(Color c) => Paint()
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
    // Anticipation squish while the finger is down.
    canvas.translate(12, 21);
    canvas.scale(1 + 0.06 * press, 1 - 0.12 * press);
    canvas.translate(-12, -21);

    switch (glyph) {
      case _Glyph.calendar:
        _calendar(canvas);
        break;
      case _Glyph.book:
        _book(canvas);
        break;
      case _Glyph.cap:
        _cap(canvas);
        break;
      case _Glyph.chat:
        _chat(canvas);
        break;
      case _Glyph.person:
        _person(canvas);
        break;
    }
  }

  // ── Home: calendar ──────────────────────────────────────────────────
  void _calendar(Canvas c) {
    final squash = _damp(_seg(t, 0.0, 0.8), 2);
    c.save();
    c.translate(12, 21);
    c.scale(1 + 0.05 * squash, 1 - 0.08 * squash);
    c.translate(-12, -21);

    final body = Path()
      ..addRRect(RRect.fromLTRBR(3, 5, 21, 21, const Radius.circular(3.5)));
    c.drawPath(body, _fill(_body));
    c.drawPath(body, _stroke(color));
    c.drawLine(const Offset(3.9, 10), const Offset(20.1, 10), _stroke(_detail));

    // Binder rings jump one after the other.
    final r1 = -2.0 * _arc(_seg(t, 0.0, 0.35));
    final r2 = -2.0 * _arc(_seg(t, 0.12, 0.47));
    c.drawLine(Offset(8, 3 + r1), Offset(8, 7 + r1), _stroke(color));
    c.drawLine(Offset(16, 3 + r2), Offset(16, 7 + r2), _stroke(color));

    // Check mark draws itself (selected state).
    final prog = Curves.easeOutCubic.transform(_seg(t, 0.3, 0.8));
    if (fill > 0.01 && prog > 0) {
      final check = Path()
        ..moveTo(8.6, 15.4)
        ..lineTo(11, 17.8)
        ..lineTo(15.6, 13.2);
      c.drawPath(
        _partial(check, prog),
        _stroke(_detail.withValues(alpha: fill), 2),
      );
    }
    c.restore();
  }

  // ── Learning: book with turning pages ───────────────────────────────
  void _book(Canvas c) {
    final squash = _damp(_seg(t, 0.0, 0.9), 2);
    c.save();
    c.translate(12, 20.5);
    c.scale(1 + 0.04 * squash, 1 - 0.06 * squash);
    c.translate(-12, -20.5);

    final left = Path()
      ..moveTo(12, 7)
      ..cubicTo(9.5, 5.3, 6.5, 5, 3, 5.5)
      ..lineTo(3, 19)
      ..cubicTo(6.5, 18.5, 9.5, 18.8, 12, 20.5)
      ..close();
    final right = Path()
      ..moveTo(12, 7)
      ..cubicTo(14.5, 5.3, 17.5, 5, 21, 5.5)
      ..lineTo(21, 19)
      ..cubicTo(17.5, 18.5, 14.5, 18.8, 12, 20.5)
      ..close();
    for (final page in [left, right]) {
      c.drawPath(page, _fill(_body));
      c.drawPath(page, _stroke(color));
    }
    c.drawLine(const Offset(12, 7), const Offset(12, 20.5), _stroke(_detail));

    // Two pages turn over, staggered.
    final pageFill = Color.lerp(cutout, color, fill)!;
    final pageEdge = Color.lerp(color, cutout, fill)!;
    for (final window in const [
      [0.05, 0.62],
      [0.25, 0.85],
    ]) {
      final p = Curves.easeInOutCubic.transform(_seg(t, window[0], window[1]));
      if (p <= 0 || p >= 1) continue;
      final cosA = math.cos(math.pi * p);
      final lift = 1.8 * math.sin(math.pi * p);
      final x = 12 + 9 * cosA;
      final sheet = Path()
        ..moveTo(12, 7)
        ..quadraticBezierTo(12 + 4.5 * cosA, 4.9 - lift, x, 5.5 - lift)
        ..lineTo(x, 19 - lift * 0.4)
        ..quadraticBezierTo(12 + 4.5 * cosA, 18.4 - lift * 0.2, 12, 20.5)
        ..close();
      c.drawPath(sheet, _fill(pageFill));
      c.drawPath(sheet, _stroke(pageEdge, 1.5));
    }
    c.restore();
  }

  // ── School: graduation cap with swinging tassel ─────────────────────
  void _cap(Canvas c) {
    final hop = _arc(_seg(t, 0.0, 0.45));
    c.save();
    c.translate(12, 12);
    c.translate(0, -3 * hop);
    c.rotate(-0.14 * hop);
    c.translate(-12, -12);

    final base = Path()
      ..moveTo(6, 10.8)
      ..lineTo(6, 15.3)
      ..cubicTo(6, 17.3, 8.7, 19, 12, 19)
      ..cubicTo(15.3, 19, 18, 17.3, 18, 15.3)
      ..lineTo(18, 10.8);
    c.drawPath(Path.from(base)..close(), _fill(_body));
    c.drawPath(base, _stroke(color));

    final board = Path()
      ..moveTo(12, 4)
      ..lineTo(22, 9)
      ..lineTo(12, 14)
      ..lineTo(2, 9)
      ..close();
    c.drawPath(board, _fill(Color.lerp(cutout, color, fill)!));
    c.drawPath(board, _stroke(color));

    if (fill > 0.01) {
      final seam = Path()
        ..moveTo(6.6, 12.2)
        ..lineTo(12, 15.1)
        ..lineTo(17.4, 12.2);
      c.drawPath(seam, _stroke(cutout.withValues(alpha: fill), 1.2));
    }

    // Tassel: pendulum swing from the board edge.
    final s = _seg(t, 0.15, 1.0);
    final swing = 0.75 * math.sin(s * 3 * math.pi) * (1 - s);
    c.save();
    c.translate(20, 10);
    c.rotate(swing);
    c.drawLine(Offset.zero, const Offset(0, 5.2), _stroke(color, 1.6));
    c.drawCircle(const Offset(0, 6.2), 1.2, _fill(color));
    c.restore();

    c.restore();
  }

  // ── Chat: bubble pops, typing dots bounce ───────────────────────────
  void _chat(Canvas c) {
    final pop = _damp(_seg(t, 0.0, 0.7), 2);
    c.save();
    c.translate(6, 20);
    c.scale(1 + 0.10 * pop, 1 + 0.10 * pop);
    c.rotate(-0.05 * pop);
    c.translate(-6, -20);

    final bubble = Path()
      ..moveTo(12, 3.5)
      ..cubicTo(6.8, 3.5, 3, 7, 3, 11.3)
      ..cubicTo(3, 13.6, 4.1, 15.6, 5.9, 17)
      ..lineTo(5, 20.5)
      ..lineTo(9.3, 18.6)
      ..cubicTo(10.2, 18.9, 11.1, 19, 12, 19)
      ..cubicTo(17.2, 19, 21, 15.6, 21, 11.3)
      ..cubicTo(21, 7, 17.2, 3.5, 12, 3.5)
      ..close();
    c.drawPath(bubble, _fill(_body));
    c.drawPath(bubble, _stroke(color));

    if (t < 1) {
      final env = (_arc(t) * 2.2).clamp(0.0, 1.0);
      for (var i = 0; i < 3; i++) {
        final a = 0.10 + 0.12 * i;
        final dy = -1.8 * _arc(_seg(t, a, a + 0.28)) -
            1.2 * _arc(_seg(t, a + 0.36, a + 0.6));
        c.drawCircle(
          Offset(8 + 4.0 * i, 11.3 + dy),
          1.3,
          _fill(_detail.withValues(alpha: env)),
        );
      }
    }
    c.restore();
  }

  // ── You: person hops, nods, shrugs ──────────────────────────────────
  void _person(Canvas c) {
    final ring = Path()
      ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9.5));
    c.drawPath(ring, _fill(_body));

    final hop = _arc(_seg(t, 0.0, 0.4));
    final nod = _damp(_seg(t, 0.3, 1.0), 2);
    final shrug = _arc(_seg(t, 0.08, 0.5));
    final silhouette = cutout.withValues(alpha: fill);

    c.save();
    c.clipPath(ring);

    // Shoulders
    c.save();
    c.translate(0, -1.2 * shrug);
    final shoulders = Path()
      ..moveTo(6.3, 18.6)
      ..cubicTo(7.5, 16.4, 9.6, 15.2, 12, 15.2)
      ..cubicTo(14.4, 15.2, 16.5, 16.4, 17.7, 18.6);
    c.drawPath(
      Path.from(shoulders)
        ..lineTo(17.7, 24)
        ..lineTo(6.3, 24)
        ..close(),
      _fill(silhouette),
    );
    c.drawPath(shoulders, _stroke(_detail));
    c.restore();

    // Head
    final head = Offset(12 + 1.0 * nod, 9.8 - 2.2 * hop + 0.5 * nod.abs());
    c.drawCircle(head, 3.1, _fill(silhouette));
    c.drawCircle(head, 3.1, _stroke(_detail));

    c.restore();
    c.drawPath(ring, _stroke(color));
  }

  @override
  bool shouldRepaint(covariant _TabGlyphPainter o) =>
      o.t != t ||
      o.fill != fill ||
      o.press != press ||
      o.color != color ||
      o.cutout != cutout ||
      o.glyph != glyph;
}

// ═══════════════════════════════════════════════════════════════════════════
// Chat unread badge — pops in/out elastically
// ═══════════════════════════════════════════════════════════════════════════

class _ChatTabIcon extends StatelessWidget {
  const _ChatTabIcon({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final count = context.select<ChatProvider, int>((c) => c.unreadCount);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          right: -9,
          top: -4,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.elasticOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: count > 0
                ? Container(
                    key: ValueKey(count > 99 ? 100 : count),
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    constraints: const BoxConstraints(minWidth: 18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF3B30),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        height: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey(0)),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Glass rim
// ═══════════════════════════════════════════════════════════════════════════

class _GlassRimPainter extends CustomPainter {
  _GlassRimPainter({required this.isDark, required this.line});
  final bool isDark;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.5),
      Radius.circular(size.height / 2),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.22 : 0.95),
          Colors.white.withValues(alpha: isDark ? 0.05 : 0.30),
          line.withValues(alpha: 0.65),
        ],
        stops: const [0, 0.5, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter old) =>
      old.isDark != isDark || old.line != line;
}
