import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'constants.dart';

/// Ported from `engine/grimoire.js`. The floating crystal book shown
/// on the world for each unlocked book cube. Includes:
///   - aura (accent-tinted, intensity from hot/current/locked)
///   - two crystal halves + outlines
///   - gem core with 6 radial spokes
///   - 4 orbiting gems when unlocked
///   - lock icon when locked
///   - beacon beams when current
///   - open pages when hot > 0.3
void drawGrimoire(
  Canvas ctx,
  double w,
  double h,
  double t, {
  required Color accent,
  double hot = 0,
  bool locked = false,
  bool current = false,
  AdventurePalette pal = AdventurePalette.light,
}) {
  final glow = locked
      ? 0.05
      : (hot > 0 ? 0.55 : 0.22) + (current ? 0.25 : 0);
  final auraR = 160 +
      hot * 55 +
      (current ? math.sin(t * 2.2) * 12 : 0);

  // Aura
  final auraRect = Rect.fromCircle(center: Offset.zero, radius: auraR);
  final aura = RadialGradient(
    colors: [
      accent.withValues(alpha: glow * 0.6),
      accent.withValues(alpha: glow * 0.22),
      accent.withValues(alpha: 0),
    ],
    stops: const [0.0, 0.4, 1.0],
  ).createShader(auraRect);
  ctx.drawCircle(Offset.zero, auraR, Paint()..shader = aura);

  final W = w * 0.5;
  final H = h * 0.55;
  final top = -H;
  final tipTop = -H * 1.15;
  final bot = H * 0.35;
  final tipBot = H * 0.5;

  // Left crystal half
  final left = Path()
    ..moveTo(0, tipTop)
    ..lineTo(-W, top + 10)
    ..lineTo(-W, bot - 4)
    ..lineTo(0, tipBot)
    ..close();
  final leftGrad = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color.lerp(accent, const Color(0xFFFFF0C8), 0.22)!.withValues(alpha: 0.95),
      Color.lerp(accent, const Color(0xFF141428), 0.28)!.withValues(alpha: 0.95),
    ],
  ).createShader(Rect.fromLTRB(-W, top, 0, bot));
  ctx.drawPath(left, Paint()..shader = leftGrad);

  // Right crystal half
  final right = Path()
    ..moveTo(0, tipTop)
    ..lineTo(W, top + 10)
    ..lineTo(W, bot - 4)
    ..lineTo(0, tipBot)
    ..close();
  final rightGrad = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color.lerp(accent, const Color(0xFF141428), 0.30)!.withValues(alpha: 0.95),
      Color.lerp(accent, const Color(0xFF0A0A1E), 0.42)!.withValues(alpha: 0.95),
    ],
  ).createShader(Rect.fromLTRB(0, top, W, bot));
  ctx.drawPath(right, Paint()..shader = rightGrad);

  // Left outline
  final leftOutline = Paint()
    ..color = Color.lerp(accent, const Color(0xFFFFF0D2), 0.4)!
        .withValues(alpha: 0.95)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  ctx.drawPath(left, leftOutline);

  // Right outline (dark)
  final rightOutline = Paint()
    ..color = const Color(0x8C000000)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;
  ctx.drawPath(right, rightOutline);

  // Center spine
  ctx.drawLine(
    Offset(0, tipTop),
    Offset(0, tipBot),
    Paint()
      ..color = Color.lerp(accent, const Color(0xFFFFF0D2), 0.4)!
          .withValues(alpha: 0.4)
      ..strokeWidth = 0.8,
  );

  final gemY = math.sin(t * 1.4) * 3;

  // Open pages when hot > 0.3
  if (!locked && hot > 0.3) {
    final openAmount = math.min(1.0, (hot - 0.3) / 0.7);
    final pageW = W * 0.9 * openAmount;
    final pageH = 44 * openAmount;

    // Left page
    final leftPg = Path()
      ..moveTo(-2, gemY - pageH * 0.18)
      ..lineTo(-pageW, gemY - pageH * 0.5)
      ..lineTo(-pageW, gemY + pageH * 0.5)
      ..lineTo(-2, gemY + pageH * 0.18)
      ..close();
    final pgL = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        const Color(0xFFF5E8C8).withValues(alpha: 0.55 * openAmount),
        const Color(0xFFFFF5DC).withValues(alpha: 0.92 * openAmount),
      ],
    ).createShader(Rect.fromLTRB(-pageW, gemY - pageH * 0.5, 0, gemY + pageH * 0.5));
    ctx.drawPath(leftPg, Paint()..shader = pgL);
    ctx.drawPath(
      leftPg,
      Paint()
        ..color = const Color(0xFFB48C50).withValues(alpha: 0.55 * openAmount)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    // Right page
    final rightPg = Path()
      ..moveTo(2, gemY - pageH * 0.18)
      ..lineTo(pageW, gemY - pageH * 0.5)
      ..lineTo(pageW, gemY + pageH * 0.5)
      ..lineTo(2, gemY + pageH * 0.18)
      ..close();
    final pgR = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        const Color(0xFFFFF5DC).withValues(alpha: 0.92 * openAmount),
        const Color(0xFFF5E8C8).withValues(alpha: 0.55 * openAmount),
      ],
    ).createShader(Rect.fromLTRB(0, gemY - pageH * 0.5, pageW, gemY + pageH * 0.5));
    ctx.drawPath(rightPg, Paint()..shader = pgR);
    ctx.drawPath(
      rightPg,
      Paint()
        ..color = const Color(0xFFB48C50).withValues(alpha: 0.55 * openAmount)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  // Gem core
  final gemR = 22 * (1 + hot * 0.35);
  final gemRect = Rect.fromCircle(center: Offset(0, gemY), radius: gemR);
  final gem = RadialGradient(
    colors: [
      Color.lerp(accent, Colors.white, 0.7)!.withValues(alpha: 0.95),
      accent.withValues(alpha: 0.7),
      accent.withValues(alpha: 0),
    ],
    stops: const [0.0, 0.5, 1.0],
  ).createShader(gemRect);
  ctx.drawCircle(Offset(0, gemY), gemR, Paint()..shader = gem);

  // 6 radial spokes
  final spokePaint = Paint()
    ..color = Color.lerp(accent, Colors.white, 0.8)!.withValues(alpha: 0.85)
    ..strokeWidth = 1.0
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 6; i++) {
    final a = (i / 6) * math.pi * 2;
    ctx.drawLine(
      Offset(0, gemY),
      Offset(math.cos(a) * gemR * 0.55, gemY + math.sin(a) * gemR * 0.55),
      spokePaint,
    );
  }

  // Orbiting gems (unlocked only)
  if (!locked) {
    final orbitSpeed = 0.6 + hot * 1.0;
    for (var i = 0; i < 4; i++) {
      final a = t * orbitSpeed + i * (math.pi / 2);
      final rr = W + 26;
      final ox = math.cos(a) * rr;
      final oy = math.sin(a) * rr * 0.42 - H * 0.15;
      final depth = (math.sin(a) + 1) * 0.5;
      final sz = 4 + depth * 2;

      // Glow
      final glowRect = Rect.fromCircle(center: Offset(ox, oy), radius: sz * 3);
      final g2 = RadialGradient(
        colors: [
          pal.goldBright.withValues(alpha: 0.6 * (0.5 + depth * 0.5)),
          pal.goldBright.withValues(alpha: 0),
        ],
      ).createShader(glowRect);
      ctx.drawCircle(Offset(ox, oy), sz * 3, Paint()..shader = g2);

      // Diamond
      final diamond = Path()
        ..moveTo(ox, oy - sz)
        ..lineTo(ox + sz, oy)
        ..lineTo(ox, oy + sz)
        ..lineTo(ox - sz, oy)
        ..close();
      ctx.drawPath(
        diamond,
        Paint()
          ..color = pal.goldBright
              .withValues(alpha: (0.5 + depth * 0.5).clamp(0.0, 1.0)),
      );
    }
  }

  // Lock icon
  if (locked) {
    ctx.save();
    final lockPaint = Paint()
      ..color = pal.gold.withValues(alpha: 0.85)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;
    // Arc shackle
    final arc = Path()..addArc(
      Rect.fromCircle(center: const Offset(0, -4), radius: 6),
      math.pi, math.pi,
    );
    ctx.drawPath(arc, lockPaint);
    // Body
    ctx.drawRect(
      const Rect.fromLTWH(-8, -4, 16, 13),
      Paint()..color = pal.gold.withValues(alpha: 0.85),
    );
    // Keyhole
    ctx.drawCircle(
      const Offset(0, 2),
      2,
      Paint()..color = pal.ink.withValues(alpha: 0.85),
    );
    ctx.restore();
  }

  // Beacon beams (current + unlocked)
  if (current && !locked) {
    ctx.save();
    // Draw beams with additive blending via a saveLayer.
    ctx.saveLayer(null, Paint()..blendMode = BlendMode.screen);

    final beamH = 480.0;
    // Down beam
    final bg = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        accent.withValues(alpha: 0.55),
        accent.withValues(alpha: 0.18),
        accent.withValues(alpha: 0),
      ],
      stops: const [0.0, 0.4, 1.0],
    ).createShader(Rect.fromLTRB(-46, tipBot, 46, tipBot + beamH));
    final downBeam = Path()
      ..moveTo(-14, tipBot)
      ..lineTo(14, tipBot)
      ..lineTo(46, tipBot + beamH)
      ..lineTo(-46, tipBot + beamH)
      ..close();
    ctx.drawPath(downBeam, Paint()..shader = bg);

    // Up beam
    final up = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [
        accent.withValues(alpha: 0.4),
        accent.withValues(alpha: 0),
      ],
    ).createShader(Rect.fromLTRB(-30, tipTop - 200, 30, tipTop));
    final upBeam = Path()
      ..moveTo(-10, tipTop)
      ..lineTo(10, tipTop)
      ..lineTo(30, tipTop - 200)
      ..lineTo(-30, tipTop - 200)
      ..close();
    ctx.drawPath(upBeam, Paint()..shader = up);
    ctx.restore();  // saveLayer
    ctx.restore();  // save
  }
}
