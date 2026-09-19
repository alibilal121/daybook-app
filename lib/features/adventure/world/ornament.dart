import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import 'constants.dart';

/// Ported from `engine/ornament.js` — illuminated manuscript frame.
/// Four corner brackets, inner offsets, curved flourishes, a diamond
/// in each corner, and a top scroll with a centered dot.
void drawOrnamentFrame(
  Canvas ctx,
  double w,
  double h,
  double t,
  AdventurePalette pal,
) {
  const M = 22.0;
  const L = 120.0;

  ctx.save();
  final gold = pal.gold;

  final corners = [
    (x: M,     y: M,     dx:  1.0, dy:  1.0),
    (x: w - M, y: M,     dx: -1.0, dy:  1.0),
    (x: M,     y: h - M, dx:  1.0, dy: -1.0),
    (x: w - M, y: h - M, dx: -1.0, dy: -1.0),
  ];

  final line = Paint()
    ..color = gold.withValues(alpha: 0.55)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.1
    ..strokeCap = StrokeCap.round;

  for (final c in corners) {
    // L-bracket
    final outer = Path()
      ..moveTo(c.x + c.dx * L, c.y)
      ..lineTo(c.x, c.y)
      ..lineTo(c.x, c.y + c.dy * L);
    ctx.drawPath(outer, line);

    // Inner offset L
    final inner = Path()
      ..moveTo(c.x + c.dx * (L - 14), c.y + c.dy * 7)
      ..lineTo(c.x + c.dx * 7, c.y + c.dy * 7)
      ..lineTo(c.x + c.dx * 7, c.y + c.dy * (L - 14));
    ctx.drawPath(inner, line);

    // Curved flourish along the top arm
    final curlTop = Path()
      ..moveTo(c.x + c.dx * (L - 4), c.y + c.dy * 4)
      ..quadraticBezierTo(
        c.x + c.dx * (L - 30), c.y + c.dy * 18,
        c.x + c.dx * (L - 48), c.y + c.dy * 4,
      );
    ctx.drawPath(curlTop, line);

    // Curved flourish along the side arm
    final curlSide = Path()
      ..moveTo(c.x + c.dx * 4, c.y + c.dy * (L - 4))
      ..quadraticBezierTo(
        c.x + c.dx * 18, c.y + c.dy * (L - 30),
        c.x + c.dx * 4, c.y + c.dy * (L - 48),
      );
    ctx.drawPath(curlSide, line);

    // Diamond at corner
    final dx = c.x + c.dx * 3;
    final dy = c.y + c.dy * 3;
    final diamond = Path()
      ..moveTo(dx, dy - 4)
      ..lineTo(dx + 4, dy)
      ..lineTo(dx, dy + 4)
      ..lineTo(dx - 4, dy)
      ..close();
    ctx.drawPath(diamond, Paint()..color = gold);
  }

  // Top scroll ornament — diminishing alpha
  final scrollAlpha = 0.32;
  final cx = w / 2;
  final cy = M + 8;

  final scroll = Path()
    ..moveTo(cx - 60, cy)
    ..quadraticBezierTo(cx - 20, cy - 10, cx, cy)
    ..quadraticBezierTo(cx + 20, cy - 10, cx + 60, cy);
  ctx.drawPath(
    scroll,
    Paint()
      ..color = gold.withValues(alpha: scrollAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round,
  );

  ctx.drawCircle(cx, cy, 3, Paint()..color = gold);

  ctx.restore();
}

/// Wrapper so the painter can call this with a ui.Gradient-friendly API.
/// Silence unused import warning in some setups.
// ignore: unused_element
final _uiGradientCheck = ui.Gradient.linear(Offset.zero, Offset.zero, const []);
