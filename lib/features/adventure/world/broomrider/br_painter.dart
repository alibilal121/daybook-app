import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'br_colors.dart';
import 'br_rig.dart';
import 'br_variants.dart';

const _goldBright = Color(0xFFFFF0C4);
const _ink = Color(0xFF1A1008);

Paint _fill(Color c) => Paint()..color = c..style = PaintingStyle.fill;
Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Draw a rotated ellipse (ctx.ellipse in JS takes a rotation arg).
void _ellipse(Canvas c, double cx, double cy, double rx, double ry, double rot, Paint p) {
  c.save();
  c.translate(cx, cy);
  c.rotate(rot);
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2), p);
  c.restore();
}

// ═══════════════════════════════════════════════════════════════════════
//  MAIN ENTRY — port of drawBroomrider() in broomrider.js:191
// ═══════════════════════════════════════════════════════════════════════
void drawBroomrider(
  Canvas ctx,
  double x,
  double y,
  double t,
  double phase,
  double speed01, {
  required RiderVariant variant,
  List<Offset> trail = const [],
}) {
  final V = variant;
  final sp = speed01.clamp(0.0, 1.0);
  final ph = phase;

  _drawSparkTrail(ctx, trail, sp);
  _drawAura(ctx, x, y, t, ph, sp);

  final bob  = math.sin(t * 1.4 + ph) * 2.6;
  final lean = 0.10 + sp * 0.18 + V.leanBias;
  final wind = math.sin(t * 2.2 + ph) * (1.4 + sp * 3.2);
  final lift = 0.5 + sp * 0.7;

  ctx.save();
  ctx.translate(x, y + bob);

  _drawCape(ctx, V, wind, lift);
  _drawLeg(ctx, -1, V, t, ph);
  _drawBroomstick(ctx, V, t, ph, sp, wind);
  if (V.companion == 'cat') _drawCat(ctx, t, ph);
  if (V.companion == 'rat') _drawRat(ctx, t, ph);
  _drawLeg(ctx, +1, V, t, ph);

  // Upper body — one rotation for torso, arms and head.
  ctx.save();
  ctx.translate(0, kHipY);
  ctx.rotate(lean);

  _drawRobe(ctx, V, wind);
  _drawScarfWrap(ctx, V);

  final backHand  = toHipSpace(9, -3, lean);
  final frontGrip = _frontGrip(V.pose, t, ph, sp);
  final frontHand = toHipSpace(frontGrip.x, frontGrip.y, lean);

  _drawArm(ctx, -1, Offset(backHand.x, backHand.y), V, t, ph);
  _drawHead(ctx, V, t, ph, wind);
  _drawArm(ctx, +1, frontHand, V, t, ph);

  if (V.wand) _drawWand(ctx, frontHand, t, ph, sp);

  ctx.restore();

  _drawScarfTail(ctx, V, t, ph, sp, lean, lift);

  if (V.companion == 'owl') _drawOwl(ctx, t, sp);
  if (V.book) _drawFloatingBook(ctx, t, ph);

  ctx.restore();

  _drawMotes(ctx, x, y, t);
}

({double x, double y}) _frontGrip(String pose, double t, double ph, double sp) {
  final drift = math.sin(t * 1.6 + ph) * 0.7;
  switch (pose) {
    case 'reach':
      return (x: 25 + sp * 1.5, y: kBroomY - 2 + drift * 0.4);
    case 'grip':
      return (x: 22 - sp * 1.2, y: kBroomY - 1 + drift * 0.3);
    default: // wand
      return (x: 24, y: kBroomY - 2 + drift * 0.35);
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  BROOMSTICK — full port of broomrider.js:336-486
// ═══════════════════════════════════════════════════════════════════════
void _drawBroomstick(
  Canvas ctx,
  RiderVariant V,
  double t,
  double ph,
  double sp,
  double wind,
) {
  final flex = math.sin(t * 1.4 + ph) * 0.5;
  const tipX = 28.0;
  const backX = -26.0;
  final yy = kBroomY + flex;
  final wood = V.wood;

  ctx.save();

  // Soft shadow under the handle
  ctx.drawLine(
    Offset(tipX, yy + 0.8), Offset(backX, yy + 0.8),
    _stroke(const Color(0x80140C06), 4.4),
  );

  // Handle body — tapered gradient
  final gradRect = Rect.fromLTRB(backX, yy - 3, tipX, yy + 3);
  final grad = const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0x00000000), Color(0x00000000)],
  ).createShader(gradRect);
  // Build the gradient with the actual lighten/wood/darken values
  final realGrad = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [lighten(wood, 44), wood, darken(wood, 40)],
    stops: const [0.0, 0.45, 1.0],
  ).createShader(gradRect);

  ctx.drawLine(
    Offset(backX, yy), Offset(tipX - 6, yy),
    Paint()
      ..shader = realGrad
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round,
  );
  ctx.drawLine(
    Offset(tipX - 7, yy), Offset(tipX, yy - 1.2),
    _stroke(wood, 2.2),
  );
  // silence unused var
  // ignore: unused_local_variable
  final _ = grad;

  // Top-edge highlight
  ctx.drawLine(
    Offset(backX + 2, yy - 1.1), Offset(tipX - 7, yy - 1.1),
    _stroke(withAlpha(lighten(wood, 70), 0.55), 0.7),
  );

  // Grain
  final grainPaint = _stroke(const Color(0x61231A08), 0.35);
  for (var i = -1; i <= 1; i++) {
    ctx.drawLine(
      Offset(backX + 4, yy + i * 0.7),
      Offset(tipX - 9, yy + i * 0.7),
      grainPaint,
    );
  }

  // Brass bands
  for (final bx in [tipX - 9, -4]) {
    _ellipse(ctx, bx, yy, 1.3, 2.2, 0, _fill(V.trim));
  }
  _ellipse(ctx, tipX - 9, yy - 0.9, 0.8, 0.8, 0, _fill(withAlpha(_goldBright, 0.7)));

  // Bristle collar
  _ellipse(ctx, backX + 1, yy, 2.6, 4, 0, _fill(const Color(0xFF4A3324)));
  ctx.drawLine(
    Offset(backX + 1, yy - 3.4), Offset(backX + 1, yy + 3.4),
    _stroke(const Color(0x59DCBE8C), 0.5),
  );

  // Bristles — 22 strands fanning
  const tipBX = -43.0;
  const n = 22;
  for (var i = 0; i < n; i++) {
    final row = i / (n - 1) - 0.5;
    final spread = row * 7.6;
    final curl = wind * 0.28 + row * 1.6;
    final shade = 1 - row.abs() * 0.7;
    final jag = (i % 3) * 1.6;
    final r = (150 * shade + 40).round();
    final g = (108 * shade + 28).round();
    final b = (64 * shade + 18).round();

    final path = Path()..moveTo(backX, yy + row * 1.4)
      ..quadraticBezierTo(
        backX - 8, yy + spread * 0.5 + curl * 0.5,
        tipBX + jag + row.abs() * 3.5, yy + spread + curl,
      );
    ctx.drawPath(
      path,
      Paint()
        ..color = Color.fromARGB(255, r, g, b)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.65 + (1 - row.abs()) * 0.45
        ..strokeCap = StrokeCap.round,
    );
  }

  // Dark strands for depth
  final darkStrandPaint = _stroke(const Color(0xA62E1C0C), 0.5);
  for (var i = 0; i < 5; i++) {
    final row = (i / 4 - 0.5) * 0.9;
    final p = Path()..moveTo(backX, yy + row * 1.4)
      ..quadraticBezierTo(backX - 8, yy + row * 4.2, tipBX + 3, yy + row * 8.4 + wind * 0.2);
    ctx.drawPath(p, darkStrandPaint);
  }

  // Underside shadow
  final underPath = Path()..moveTo(backX - 1, yy + 2.8)
    ..quadraticBezierTo(backX - 9, yy + 5, tipBX + 5, yy + 5.4);
  ctx.drawPath(underPath, _stroke(const Color(0x731E1006), 1.0));

  // Stirrup straps
  for (final sx in [-8.0, 10.0]) {
    final p = Path()..addArc(
      Rect.fromCircle(center: Offset(sx, yy + 3.2), radius: 2.2),
      math.pi * 1.08,
      math.pi * 1.04,
    );
    ctx.drawPath(p, _stroke(const Color(0xFF3A2A1F), 0.9));
  }

  // Exhaust dust at speed
  if (sp > 0.22) {
    final count = (sp * 9).floor();
    ctx.save();
    for (var i = 0; i < count; i++) {
      final a = (t * 3 + i * 2.1) % (math.pi * 2);
      final rr = 2 + ((t * 14 + i * 7) % 10);
      final alpha = 0.45 * sp * (1 - rr / 12);
      final col = (i % 2 == 1 ? _goldBright : const Color(0xFFE8C87A))
          .withValues(alpha: alpha.clamp(0.0, 1.0));
      ctx.drawCircle(
        Offset(tipBX - rr, yy + math.sin(a) * 5),
        0.9,
        Paint()..color = col..blendMode = BlendMode.screen,
      );
    }
    ctx.restore();
  }

  ctx.restore();
}

// ═══════════════════════════════════════════════════════════════════════
//  CAPE — full port of broomrider.js:807-859
// ═══════════════════════════════════════════════════════════════════════
void _drawCape(Canvas ctx, RiderVariant V, double wind, double lift) {
  final outer = V.cape ?? darken(V.robe, 22);
  final topY = kHipY + kShoulderY + 2;
  final w = wind * 0.8;

  ctx.save();

  // Tapered sheet streaming off the shoulders
  final sheet = Path()
    ..moveTo(-3, topY + 1)
    ..quadraticBezierTo(-12 - w, topY + 2 - lift, -21 - w * 1.6, topY + 7 - lift * 1.3)
    ..quadraticBezierTo(-25 - w * 1.8, topY + 10, -20 - w * 1.2, topY + 12.5)
    ..quadraticBezierTo(-12 - w * 0.7, topY + 15, -5.5, topY + 14.5)
    ..quadraticBezierTo(-3.4, topY + 8, -3, topY + 2)
    ..close();
  ctx.drawPath(sheet, _fill(outer));

  // Lining catching light along the top fold
  final lining = Path()
    ..moveTo(-3, topY + 1)
    ..quadraticBezierTo(-12 - w, topY + 1.5 - lift, -20 - w * 1.6, topY + 6 - lift * 1.3)
    ..quadraticBezierTo(-14 - w, topY + 7.5, -3.4, topY + 5)
    ..close();
  ctx.drawPath(lining, _fill(withAlpha(lighten(outer, 66), 0.26)));

  // Two quiet folds
  final foldPaint = _stroke(withAlpha(darken(outer, 40), 0.55), 0.55);
  for (var i = 0; i < 2; i++) {
    final off = 7 + i * 6;
    final p = Path()..moveTo(-off * 0.55 - w * 0.3, topY + 4 + i)
      ..quadraticBezierTo(-off - w, topY + 9, -off - 2 - w * 1.1, topY + 13.5 - i);
    ctx.drawPath(p, foldPaint);
  }

  // Trim along the trailing hem
  final trimPath = Path()..moveTo(-20 - w * 1.2, topY + 12.5)
    ..quadraticBezierTo(-12 - w * 0.7, topY + 15, -5.5, topY + 14.5);
  ctx.drawPath(trimPath, _stroke(withAlpha(V.trim, 0.35), 0.55));

  ctx.restore();
}

// ═══════════════════════════════════════════════════════════════════════
//  HEAD — full port of broomrider.js:859-1052
// ═══════════════════════════════════════════════════════════════════════
void _drawHead(Canvas ctx, RiderVariant V, double t, double ph, double wind) {
  const cx = 0.0;
  const cy = kHeadY;
  const r = kHeadR;
  final blink = ((t * 1.05 + ph) % 5.2) < 0.13;

  // Neck
  final neckPath = Path()
    ..moveTo(-2.9, cy + r - 1)
    ..lineTo(2.9, cy + r - 1)
    ..lineTo(2.4, cy + r + 3.5)
    ..lineTo(-2.4, cy + r + 3.5)
    ..close();
  ctx.drawPath(neckPath, _fill(V.skinShade));

  _drawHairBack(ctx, cx, cy, r, V, wind);

  // Ears
  for (final s in [-1.0, 1.0]) {
    _ellipse(ctx, cx + s * (r - 0.6), cy + 1.4, 1.6, 2.4, 0, _fill(V.skin));
  }
  for (final s in [-1.0, 1.0]) {
    final p = Path()..addArc(
      Rect.fromCircle(center: Offset(cx + s * (r - 0.6), cy + 1.4), radius: 0.9),
      0, math.pi * 2,
    );
    ctx.drawPath(p, _stroke(withAlpha(V.skinShade, 0.75), 0.4));
  }

  // Face
  final face = Path()
    ..moveTo(cx - r, cy - 1)
    ..quadraticBezierTo(cx - r, cy - r - 1.5, cx, cy - r - 1.5)
    ..quadraticBezierTo(cx + r, cy - r - 1.5, cx + r, cy - 1)
    ..quadraticBezierTo(cx + r - 0.3, cy + 5.5, cx, cy + r + 0.6)
    ..quadraticBezierTo(cx - r + 0.3, cy + 5.5, cx - r, cy - 1)
    ..close();
  ctx.drawPath(face, _fill(V.skin));

  // Core shadow left side
  _ellipse(ctx, cx - 4.4, cy + 1.5, 3.2, r * 0.72, 0.12,
      _fill(withAlpha(V.skinShade, 0.26)));

  // Cheek warmth
  _ellipse(ctx, cx - 5, cy + 2.6, 2.2, 1.3, 0, _fill(const Color(0x3DD87460)));
  _ellipse(ctx, cx + 5, cy + 2.6, 2.2, 1.3, 0, _fill(const Color(0x3DD87460)));

  // Chin light
  _ellipse(ctx, cx + 1.8, cy + 5.4, 2.8, 1.2, 0, _fill(const Color(0x42FFF8EB)));

  // Freckles
  if (V.freckles) {
    const pts = [
      [-5.2, 2.2], [-3.6, 3.1], [-6.2, 3.4],
      [5.2, 2.2], [3.6, 3.1], [6.2, 3.4], [0, 4],
    ];
    for (final pt in pts) {
      ctx.drawCircle(
        Offset(cx + pt[0], cy + pt[1]),
        0.42,
        _fill(const Color(0x8096502D)),
      );
    }
  }

  const eyeY = -0.4;  // relative to cy
  const eyeX = 3.3;

  if (!blink) {
    // Eye whites
    _ellipse(ctx, cx - eyeX, cy + eyeY, 2.4, 2.2, 0, _fill(Colors.white));
    _ellipse(ctx, cx + eyeX, cy + eyeY, 2.4, 2.2, 0, _fill(Colors.white));

    final gaze = math.sin(t * 0.7 + ph) * 0.35;
    ctx.drawCircle(
      Offset(cx - eyeX + 0.45 + gaze, cy + eyeY + 0.2), 1.35, _fill(V.eye),
    );
    ctx.drawCircle(
      Offset(cx + eyeX + 0.45 + gaze, cy + eyeY + 0.2), 1.35, _fill(V.eye),
    );
    ctx.drawCircle(
      Offset(cx - eyeX + 0.45 + gaze, cy + eyeY + 0.2), 0.7, _fill(_ink),
    );
    ctx.drawCircle(
      Offset(cx + eyeX + 0.45 + gaze, cy + eyeY + 0.2), 0.7, _fill(_ink),
    );

    ctx.drawCircle(
      Offset(cx - eyeX - 0.3, cy + eyeY - 0.8), 0.52,
      _fill(const Color(0xF2FFFFFF)),
    );
    ctx.drawCircle(
      Offset(cx + eyeX - 0.3, cy + eyeY - 0.8), 0.52,
      _fill(const Color(0xF2FFFFFF)),
    );

    // Lash line
    final lashPaint = _stroke(withAlpha(V.hairDark, 0.85), 0.6);
    final lashL = Path()..addArc(
      Rect.fromCircle(center: Offset(cx - eyeX, cy + eyeY), radius: 2.4),
      math.pi * 1.08, math.pi * 0.84,
    );
    final lashR = Path()..addArc(
      Rect.fromCircle(center: Offset(cx + eyeX, cy + eyeY), radius: 2.4),
      math.pi * 1.08, math.pi * 0.84,
    );
    ctx.drawPath(lashL, lashPaint);
    ctx.drawPath(lashR, lashPaint);
  } else {
    final closedPaint = _stroke(_ink, 0.85);
    final closed = Path()
      ..moveTo(cx - eyeX - 2, cy + eyeY)
      ..quadraticBezierTo(cx - eyeX, cy + eyeY + 1, cx - eyeX + 2, cy + eyeY)
      ..moveTo(cx + eyeX - 2, cy + eyeY)
      ..quadraticBezierTo(cx + eyeX, cy + eyeY + 1, cx + eyeX + 2, cy + eyeY);
    ctx.drawPath(closed, closedPaint);
  }

  // Brows
  final browPaint = _stroke(V.hairDark, 0.95);
  final brows = Path()
    ..moveTo(cx - 5.7, cy - 4.4)
    ..quadraticBezierTo(cx - 3.4, cy - 5.4, cx - 1.2, cy - 4.6)
    ..moveTo(cx + 1.2, cy - 4.6)
    ..quadraticBezierTo(cx + 3.4, cy - 5.4, cx + 5.7, cy - 4.4);
  ctx.drawPath(brows, browPaint);

  // Spectacles
  if (V.glasses) {
    const lens = 3.2;
    // lens fill
    _ellipse(ctx, cx - eyeX, cy + eyeY, lens, lens, 0,
        _fill(const Color(0x2EB2D8FF)));
    _ellipse(ctx, cx + eyeX, cy + eyeY, lens, lens, 0,
        _fill(const Color(0x2EB2D8FF)));

    // glare
    final glarePaint = _stroke(const Color(0x8CFFFFFF), 0.8);
    final glareL = Path()..addArc(
      Rect.fromCircle(center: Offset(cx - eyeX, cy + eyeY), radius: lens - 1),
      math.pi * 1.15, math.pi * 0.40,
    );
    final glareR = Path()..addArc(
      Rect.fromCircle(center: Offset(cx + eyeX, cy + eyeY), radius: lens - 1),
      math.pi * 1.15, math.pi * 0.40,
    );
    ctx.drawPath(glareL, glarePaint);
    ctx.drawPath(glareR, glarePaint);

    // rims
    final rimPaint = _stroke(const Color(0xFF2A2118), 1.0);
    ctx.drawPath(
      Path()..addArc(
        Rect.fromCircle(center: Offset(cx - eyeX, cy + eyeY), radius: lens),
        0, math.pi * 2,
      ),
      rimPaint,
    );
    ctx.drawPath(
      Path()..addArc(
        Rect.fromCircle(center: Offset(cx + eyeX, cy + eyeY), radius: lens),
        0, math.pi * 2,
      ),
      rimPaint,
    );

    // bridge
    final bridge = Path()..moveTo(cx - eyeX + lens, cy + eyeY - 0.4)
      ..quadraticBezierTo(cx, cy + eyeY - 1.2, cx + eyeX - lens, cy + eyeY - 0.4);
    ctx.drawPath(bridge, _stroke(const Color(0xFF2A2118), 0.8));

    // temples
    final temples = Path()
      ..moveTo(cx - eyeX - lens, cy + eyeY - 0.2)
      ..lineTo(cx - r + 0.4, cy + eyeY + 0.8)
      ..moveTo(cx + eyeX + lens, cy + eyeY - 0.2)
      ..lineTo(cx + r - 0.4, cy + eyeY + 0.8);
    ctx.drawPath(temples, _stroke(const Color(0xFF2A2118), 0.8));
  }

  // Nose
  final nose = Path()..moveTo(cx + 0.4, cy + 1.4)
    ..quadraticBezierTo(cx + 1.3, cy + 3, cx + 0.1, cy + 3.2);
  ctx.drawPath(nose, _stroke(withAlpha(V.skinShade, 0.8), 0.7));

  // Mouth
  final mouth = Path()..moveTo(cx - 1.8, cy + 5.4)
    ..quadraticBezierTo(cx + 0.6, cy + 6.8, cx + 2.8, cy + 5.3);
  ctx.drawPath(mouth, _stroke(const Color(0xFF8A3F30), 0.8));

  _drawHairFront(ctx, cx, cy, r, V, wind);
}

// ═══════════════════════════════════════════════════════════════════════
//  STUBS — placeholder silhouettes.
//  Each TODO points to the JS line range in broomrider.js.
// ═══════════════════════════════════════════════════════════════════════

void _drawSparkTrail(Canvas ctx, List<Offset> trail, double sp) {
  if (trail.isEmpty) return;
  const gold = Color(0xFFE8C87A);
  ctx.save();
  for (var i = 0; i < trail.length; i++) {
    final pt = trail[i];
    final fade = 1 - i / trail.length;
    final a = fade * fade * (0.32 + sp * 0.3);
    final r = math.max(0.8, (4.2 - i * 0.16) * fade);
    final dot = Paint()
      ..color = (i % 3 == 0 ? _goldBright : gold)
          .withValues(alpha: a.clamp(0.0, 1.0))
      ..blendMode = BlendMode.screen;
    ctx.drawCircle(Offset(pt.dx, pt.dy + 4), r, dot);

    if (i % 4 == 0 && r > 2.4) {
      final cross = Paint()
        ..color = _goldBright.withValues(alpha: (a * 0.4).clamp(0.0, 1.0))
        ..strokeWidth = 0.8
        ..strokeCap = StrokeCap.round
        ..blendMode = BlendMode.screen;
      ctx.drawLine(
        Offset(pt.dx - r * 1.4, pt.dy + 4),
        Offset(pt.dx + r * 1.4, pt.dy + 4),
        cross,
      );
      ctx.drawLine(
        Offset(pt.dx, pt.dy + 4 - r * 1.4),
        Offset(pt.dx, pt.dy + 4 + r * 1.4),
        cross,
      );
    }
  }
  ctx.restore();
}

void _drawAura(Canvas ctx, double x, double y, double t, double ph, double sp) {
  ctx.save();
  final r = 44 + math.sin(t * 1.5 + ph) * 2.5 + sp * 10;
  final rect = Rect.fromCircle(center: Offset(x, y - 26), radius: r);
  final grad = RadialGradient(
    colors: const [
      Color(0x00E8C87A),
      Color(0x08E8C87A),
      Color(0x0FE8C87A),
      Color(0x00E8C87A),
    ],
    stops: const [0.0, 0.62, 0.9, 1.0],
  ).createShader(rect);
  ctx.drawCircle(
    Offset(x, y - 26),
    r,
    Paint()
      ..shader = grad
      ..blendMode = BlendMode.screen,
  );
  ctx.restore();
}

void _drawMotes(Canvas ctx, double x, double y, double t) {
  ctx.save();
  for (var i = 0; i < 6; i++) {
    final a = t * 0.8 + i * (math.pi / 3);
    final rr = 36 + math.sin(t * 1.3 + i) * 6;
    final mx = x + math.cos(a) * rr;
    final my = y - 26 + math.sin(a) * rr * 0.45;
    final tw = 0.45 + 0.55 * math.sin(t * 2 + i * 1.7);
    ctx.drawCircle(
      Offset(mx, my),
      1.4,
      Paint()
        ..color = _goldBright.withValues(alpha: (0.3 + tw * 0.4).clamp(0.0, 1.0))
        ..blendMode = BlendMode.screen,
    );
  }
  ctx.restore();
}

void _drawLeg(Canvas ctx, int side, RiderVariant V, double t, double ph) {
  final sway = math.sin(t * 1.6 + ph + side) * 0.7;
  final hipX = side * 3.6;
  const hipY = kHipY + 1;
  final kneeX = side * 11.0;
  final kneeY = -4.5 + sway * 0.4;
  final ankX = side * 9.5;
  const ankY = kBroomY - 1;

  final near = side > 0;
  final cloth = near ? V.robeDark : darken(V.robeDark, 16);

  // trouser
  final trouser = Path()..moveTo(hipX, hipY)
    ..quadraticBezierTo(kneeX + side * 1.5, kneeY - 2, kneeX, kneeY);
  ctx.drawPath(trouser, _stroke(cloth, 5.0));

  // boot shaft
  final boot = Path()..moveTo(kneeX, kneeY)
    ..quadraticBezierTo(kneeX + side * 0.5, ankY - 3, ankX, ankY);
  ctx.drawPath(boot, _stroke(near
      ? const Color(0xFF3A2A20)
      : const Color(0xFF2C2019), 4.2));

  // boot cuff
  _ellipse(ctx, kneeX, kneeY + 0.5, 2.6, 1.4, side * 0.3,
      _fill(near ? const Color(0xFF54402F) : const Color(0xFF3F2F23)));

  // foot
  _ellipse(ctx, ankX + side * 1.6, ankY + 0.6, 3.6, 2.0, side * 0.18,
      _fill(near ? const Color(0xFF2A1E18) : const Color(0xFF20160F)));
  _ellipse(ctx, ankX + side * 1.4, ankY - 0.3, 2.6, 0.8, 0,
      _fill(const Color(0x29FFE1B4)));
}

void _drawArm(Canvas ctx, int side, Offset hand, RiderVariant V, double t, double ph) {
  final sway = math.sin(t * 1.6 + ph + side * 0.6) * 0.5;
  final sx = side * 6.2;
  final sy = kShoulderY + 1 + sway * 0.4;
  final hx = hand.dx;
  final hy = hand.dy;

  final dx = hx - sx;
  final dy = hy - sy;
  final len = math.sqrt(dx * dx + dy * dy);
  final l = len == 0 ? 1.0 : len;
  final nx = -dy / l;
  final ny = dx / l;
  final bend = side > 0 ? 3.4 : -2.8;
  final ex = (sx + hx) / 2 + nx * bend;
  final ey = (sy + hy) / 2 + ny * bend;

  final sleeve = side > 0 ? V.robe : darken(V.robe, 18);

  // Sleeve — outer
  final outer = Path()..moveTo(sx, sy)
    ..quadraticBezierTo(ex, ey, hx, hy);
  ctx.drawPath(outer, _stroke(darken(sleeve, 28), 5.4));

  // Sleeve — inner
  ctx.drawPath(outer, _stroke(sleeve, 3.8));

  // Top highlight
  final highlight = Path()..moveTo(sx, sy - 1.4)
    ..quadraticBezierTo(ex, ey - 1.4, hx - dx * 0.18, hy - 1.2);
  ctx.drawPath(highlight, _stroke(withAlpha(lighten(sleeve, 60), 0.3), 1.0));

  // Cuff
  final ca = math.atan2(hy - ey, hx - ex);
  ctx.save();
  ctx.translate(hx - math.cos(ca) * 2.6, hy - math.sin(ca) * 2.6);
  ctx.rotate(ca);
  _ellipse(ctx, 0, 0, 1.4, 2.6, 0, _fill(V.trim));
  ctx.restore();

  // Hand
  _ellipse(ctx, hx, hy, 2.1, 1.9, ca, _fill(V.skin));
  _ellipse(ctx, hx, hy + 1, 1.9, 0.8, ca, _fill(withAlpha(V.skinShade, 0.55)));

  final knucklePaint = _stroke(withAlpha(darken(V.skin, 55), 0.7), 0.4);
  for (var k = -1; k <= 1; k++) {
    ctx.drawLine(
      Offset(hx - 1.4, hy + k * 0.75),
      Offset(hx + 1.4, hy + k * 0.75),
      knucklePaint,
    );
  }
}

void _drawRobe(Canvas ctx, RiderVariant V, double wind) {
  const sy = kShoulderY;
  final gradRect = Rect.fromLTRB(0, sy - 3, 0, 6);
  final grad = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [V.robeLight, V.robe, V.robeDark],
    stops: const [0.0, 0.55, 1.0],
  ).createShader(gradRect);

  final robePath = Path()
    ..moveTo(-8, sy)
    ..quadraticBezierTo(-9.6, sy + 9, -8.6, sy + 16)
    ..quadraticBezierTo(-9, -4, -9.6, 1.5)
    ..lineTo(9, 1.5)
    ..quadraticBezierTo(8.4, -4, 8.6, sy + 16)
    ..quadraticBezierTo(9.6, sy + 9, 8, sy)
    ..quadraticBezierTo(0, sy - 3.2, -8, sy)
    ..close();
  ctx.drawPath(robePath, Paint()..shader = grad);

  if (V.knit != null) {
    final knitPath = Path()
      ..moveTo(-7.4, sy + 1.5)
      ..quadraticBezierTo(-8.6, sy + 10, -7.8, -6)
      ..lineTo(7.8, -6)
      ..quadraticBezierTo(8.6, sy + 10, 7.4, sy + 1.5)
      ..quadraticBezierTo(0, sy - 1, -7.4, sy + 1.5)
      ..close();
    ctx.drawPath(knitPath, _fill(V.knit!));

    final cablePaint = _stroke(withAlpha(lighten(V.knit!, 60), 0.4), 0.6);
    for (var i = 0; i < 3; i++) {
      final yy = sy + 6 + i * 5.5;
      final diamond = Path()
        ..moveTo(-4.5, yy)
        ..lineTo(0, yy - 2.4)
        ..lineTo(4.5, yy)
        ..lineTo(0, yy + 2.4)
        ..close();
      ctx.drawPath(diamond, cablePaint);
    }
    ctx.drawLine(
      const Offset(-7.8, -6.4),
      const Offset(7.8, -6.4),
      _stroke(withAlpha(darken(V.knit!, 30), 0.8), 1.4),
    );
  }

  final placket = Path()
    ..moveTo(-3.4, sy + 5)
    ..quadraticBezierTo(-4.4, -6, -5, 3)
    ..moveTo(3.4, sy + 5)
    ..quadraticBezierTo(4.4, -6, 5, 3);
  ctx.drawPath(placket, _stroke(withAlpha(V.robeDark, 0.75), 0.7));

  _ellipse(ctx, -3, sy + 2, 4.5, 2.2, -0.25,
      _fill(const Color(0x1FFFE6BE)));

  ctx.drawCircle(const Offset(0, kShoulderY + 4.5), 1.3, _fill(V.trim));

  final hem = Path()
    ..moveTo(-9.6, 1.5)
    ..lineTo(-12.6 - wind * 0.6, 5.4 + wind * 0.3)
    ..lineTo(-6.6, 3.4)
    ..lineTo(-2.8, 5.6)
    ..lineTo(0.6, 3.4)
    ..lineTo(4, 5.6)
    ..lineTo(7, 3.4)
    ..lineTo(10.4 - wind * 0.3, 5.2)
    ..lineTo(9, 1.5)
    ..close();
  ctx.drawPath(hem, _fill(V.robeDark));
}

void _drawScarfWrap(Canvas ctx, RiderVariant V) {
  const ny = kShoulderY - 1.5;
  const rx = 6.4;
  const ry = 3.2;
  final wrapRect = Rect.fromCenter(
    center: const Offset(0, ny),
    width: rx * 2,
    height: ry * 2,
  );

  // Base wrap
  ctx.drawOval(wrapRect, _fill(V.scarfA));

  // Stripes clipped to the wrap ellipse
  ctx.save();
  ctx.clipPath(Path()..addOval(wrapRect));
  final stripePaint = _fill(V.scarfB);
  for (var i = -2; i <= 2; i++) {
    ctx.drawRect(
      Rect.fromLTWH(i * 3 - 0.6, ny - 4, 1.4, 8),
      stripePaint,
    );
  }
  ctx.restore();

  // Outline
  ctx.drawOval(
    wrapRect,
    _stroke(withAlpha(V.scarfDark, 0.7), 0.6),
  );
}

void _drawScarfTail(
  Canvas ctx,
  RiderVariant V,
  double t,
  double ph,
  double sp,
  double lean,
  double lift,
) {
  // Anchor at the nape, in world space, following the lean
  final c = math.cos(lean);
  final s = math.sin(lean);
  const nx = -3.5;
  const ny = kShoulderY + 1;
  final ax = nx * c - ny * s;
  final ay = kHipY + nx * s + ny * c;

  const segs = 5;
  final step = 3.8 + sp * 1.6;

  // Centreline points
  final xs = List<double>.filled(segs + 1, 0);
  final ys = List<double>.filled(segs + 1, 0);
  final hs = List<double>.filled(segs + 1, 0);
  for (var i = 0; i <= segs; i++) {
    final px = ax - i * step;
    final wave = math.sin(t * 2.3 + ph + i * 0.72) * (0.7 + i * 0.7);
    final py = ay - wave + i * 0.85 - lift * i * 0.18;
    xs[i] = px;
    ys[i] = py;
    hs[i] = 3.2 - i * 0.32;
  }

  // Continuous ribbon
  ctx.save();
  final ribbon = Path()..moveTo(xs[0], ys[0] - hs[0]);
  for (var i = 1; i <= segs; i++) {
    ribbon.quadraticBezierTo(
      (xs[i - 1] + xs[i]) / 2,
      ys[i - 1] - hs[i - 1],
      xs[i],
      ys[i] - hs[i],
    );
  }
  for (var i = segs; i > 0; i--) {
    ribbon.quadraticBezierTo(
      (xs[i] + xs[i - 1]) / 2,
      ys[i] + hs[i],
      xs[i - 1],
      ys[i - 1] + hs[i - 1],
    );
  }
  ribbon.close();
  ctx.drawPath(ribbon, _fill(V.scarfA));

  // Stripes clipped to the ribbon
  ctx.save();
  ctx.clipPath(ribbon);
  final stripePaint = _fill(V.scarfB);
  for (var i = 1; i <= segs; i += 2) {
    ctx.save();
    ctx.translate(xs[i], ys[i]);
    ctx.rotate(math.atan2(ys[i] - ys[i - 1], xs[i] - xs[i - 1]));
    ctx.drawRect(
      Rect.fromLTWH(-step * 0.5, -6, step * 0.55, 12),
      stripePaint,
    );
    ctx.restore();
  }

  // Shading along the lower edge
  final shading = Path()
    ..moveTo(xs[0], ys[0] + hs[0]);
  for (var i = 1; i <= segs; i++) {
    shading.quadraticBezierTo(
      (xs[i - 1] + xs[i]) / 2,
      ys[i - 1] + hs[i - 1],
      xs[i],
      ys[i] + hs[i],
    );
  }
  for (var i = segs; i >= 0; i--) {
    shading.lineTo(xs[i], ys[i] + hs[i] * 0.35);
  }
  shading.close();
  ctx.drawPath(shading, _fill(const Color(0x38000000)));
  ctx.restore();

  // Fringe at the tip
  final lastX = xs[segs];
  final lastY = ys[segs];
  final fringePaint = _stroke(V.scarfB, 0.7);
  for (var i = -2; i <= 2; i++) {
    ctx.drawLine(
      Offset(lastX, lastY + i * 0.95),
      Offset(lastX - 3.4, lastY + i * 1.6),
      fringePaint,
    );
  }
}

void _drawWand(Canvas ctx, Offset hand, double t, double ph, double sp) {
  const len = 15.0;
  final angle = -0.55 + math.sin(t * 1.5 + ph) * 0.06;
  final pulse = 0.5 + 0.5 * math.sin(t * 3.2);

  ctx.save();
  ctx.translate(hand.dx, hand.dy);
  ctx.rotate(angle);

  // Main wand body
  ctx.drawLine(
    const Offset(-3, 0), const Offset(len, 0),
    _stroke(const Color(0xFF2E1A0C), 1.9),
  );
  ctx.drawLine(
    const Offset(-3, -0.3), const Offset(len - 1, -0.3),
    _stroke(const Color(0xFF8A5630), 1.1),
  );

  // Grip binding
  final bindingPaint = _stroke(const Color(0xFF40281A), 0.5);
  for (var i = 0; i < 3; i++) {
    ctx.drawLine(
      Offset(-1 + i * 1.6, -1.2),
      Offset(-1 + i * 1.6, 1.2),
      bindingPaint,
    );
  }

  // Glow — radial gradient
  ctx.save();
  final glowRect = Rect.fromCircle(center: const Offset(len, 0), radius: 9);
  final glowGrad = RadialGradient(
    colors: [
      Color.fromRGBO(255, 244, 214, 0.9 * pulse),
      Color.fromRGBO(232, 200, 122, 0.32 * pulse),
      const Color(0x00E8C87A),
    ],
    stops: const [0.0, 0.45, 1.0],
  ).createShader(glowRect);
  ctx.drawCircle(
    const Offset(len, 0),
    9,
    Paint()
      ..shader = glowGrad
      ..blendMode = BlendMode.screen,
  );

  // Four-point spark
  final sl = 3 + pulse * 2 + sp * 2;
  final sparkPaint = Paint()
    ..color = Color.fromRGBO(255, 250, 226, pulse.clamp(0.0, 1.0))
    ..strokeWidth = 0.8
    ..strokeCap = StrokeCap.round;
  ctx.drawLine(Offset(len - sl, 0), Offset(len + sl, 0), sparkPaint);
  ctx.drawLine(Offset(len, -sl), Offset(len, sl), sparkPaint);
  ctx.restore();

  // Bright core
  ctx.drawCircle(
    const Offset(len, 0),
    1.3,
    _fill(Color.fromRGBO(255, 252, 236, (0.6 + pulse * 0.4).clamp(0.0, 1.0))),
  );

  ctx.restore();
}

void _drawOwl(Canvas ctx, double t, double sp) {
  final ox = -19 - math.sin(t * 0.6) * 2.5;
  final oy = -62 + math.sin(t * 1.9 + 1) * 3.4;
  final flap = math.sin(t * 6.5) * (0.55 + sp * 0.45);
  final lift = flap * 5;

  // Blue halo glow
  ctx.save();
  final glowRect = Rect.fromCircle(center: Offset(ox, oy), radius: 16);
  final glowGrad = RadialGradient(
    colors: const [Color(0x33BCDEFF), Color(0x00BCDEFF)],
    stops: const [0.0, 1.0],
  ).createShader(glowRect);
  ctx.drawCircle(
    Offset(ox, oy),
    16,
    Paint()..shader = glowGrad..blendMode = BlendMode.screen,
  );
  ctx.restore();

  // Far wing
  final farWing = Path()
    ..moveTo(ox + 3, oy - 1)
    ..quadraticBezierTo(ox + 11, oy - 7 - lift, ox + 13, oy + lift * 0.4)
    ..quadraticBezierTo(ox + 7, oy + 1.5, ox + 3, oy + 2)
    ..close();
  ctx.drawPath(farWing, _fill(const Color(0xFF2A2118)));

  // Body
  _ellipse(ctx, ox, oy, 5.2, 6.2, 0, _fill(const Color(0xFF5B4630)));
  _ellipse(ctx, ox + 0.4, oy + 1.2, 3.2, 4.2, 0, _fill(const Color(0xFFCBB48C)));
  final spotPaint = _fill(const Color(0x995A422A));
  for (var i = 0; i < 3; i++) {
    ctx.drawCircle(
      Offset(ox - 0.6 + (i % 2) * 1.6, oy + 0.4 + i * 1.5),
      0.55,
      spotPaint,
    );
  }

  // Near wing
  final nearWing = Path()
    ..moveTo(ox - 3, oy - 1)
    ..quadraticBezierTo(ox - 12, oy - 8 - lift, ox - 14, oy + lift * 0.5)
    ..quadraticBezierTo(ox - 7, oy + 1.5, ox - 3, oy + 2)
    ..close();
  ctx.drawPath(nearWing, _fill(const Color(0xFF3A2C1E)));

  final wingLine = _stroke(const Color(0x59D7BE96), 0.4);
  for (var i = 0; i < 3; i++) {
    final p = Path()..moveTo(ox - 4, oy)
      ..quadraticBezierTo(
        ox - 9, oy - 4 - lift * 0.6 + i,
        ox - 13 + i, oy + lift * 0.4 + i * 0.6,
      );
    ctx.drawPath(p, wingLine);
  }

  // Head + facial disc
  ctx.drawCircle(Offset(ox, oy - 5.4), 4.3, _fill(const Color(0xFF4A3826)));
  _ellipse(ctx, ox, oy - 5.2, 3.4, 3.0, 0, _fill(const Color(0xFFD8C39C)));

  // Tufts
  final tuftPaint = _fill(const Color(0xFF4A3826));
  for (final tri in [
    [-3.2, -8.2, -4.8, -11.4, -1.9, -9.2],
    [3.2, -8.2, 4.8, -11.4, 1.9, -9.2],
  ]) {
    final p = Path()
      ..moveTo(ox + tri[0], oy + tri[1])
      ..lineTo(ox + tri[2], oy + tri[3])
      ..lineTo(ox + tri[4], oy + tri[5])
      ..close();
    ctx.drawPath(p, tuftPaint);
  }

  // Eyes
  final owlBlink = (t * 1.3) % 6 < 0.12;
  ctx.drawCircle(Offset(ox - 1.6, oy - 5.4), 1.5, _fill(const Color(0xFFFFE2A6)));
  ctx.drawCircle(Offset(ox + 1.6, oy - 5.4), 1.5, _fill(const Color(0xFFFFE2A6)));
  if (!owlBlink) {
    final pupilPaint = _fill(const Color(0xFF0A0805));
    ctx.drawCircle(Offset(ox - 1.6, oy - 5.4), 0.75, pupilPaint);
    ctx.drawCircle(Offset(ox + 1.6, oy - 5.4), 0.75, pupilPaint);
  }

  // Beak + talons
  final beak = Path()
    ..moveTo(ox, oy - 2.6)
    ..lineTo(ox + 0.9, oy - 4.2)
    ..lineTo(ox - 0.9, oy - 4.2)
    ..close();
  ctx.drawPath(beak, _fill(const Color(0xFFD08A4E)));

  final talonPaint = _stroke(const Color(0xFFD08A4E), 0.6);
  ctx.drawLine(Offset(ox - 1.4, oy + 5.6), Offset(ox - 1.8, oy + 7.2), talonPaint);
  ctx.drawLine(Offset(ox + 1.4, oy + 5.6), Offset(ox + 1.8, oy + 7.2), talonPaint);
}

void _drawCat(Canvas ctx, double t, double ph) {
  final cx = -17.0;
  final cy = kBroomY - 4 + math.sin(t * 1.4 + ph) * 0.6;

  // Tail
  final tail = Path()..moveTo(cx - 4, cy + 2)
    ..quadraticBezierTo(
      cx - 11, cy + 2 + math.sin(t * 2.4) * 2,
      cx - 12, cy - 4 + math.sin(t * 2.4) * 2,
    );
  ctx.drawPath(tail, _stroke(const Color(0xFF8A5A32), 1.8));

  // Body
  _ellipse(ctx, cx, cy + 1, 5.6, 4.0, -0.08, _fill(const Color(0xFFA8703E)));
  _ellipse(ctx, cx + 0.6, cy + 2, 4.0, 2.4, 0, _fill(const Color(0xFFC79358)));

  // Stripes
  final stripePaint = _stroke(const Color(0x805A371A), 0.6);
  for (var i = 0; i < 3; i++) {
    ctx.drawLine(
      Offset(cx - 3 + i * 2.4, cy - 2.4),
      Offset(cx - 3.6 + i * 2.4, cy - 0.4),
      stripePaint,
    );
  }

  // Head
  ctx.drawCircle(Offset(cx + 4.4, cy - 2.6), 3.4, _fill(const Color(0xFFB27A45)));

  // Ears
  final earFill = _fill(const Color(0xFFB27A45));
  final ear1 = Path()
    ..moveTo(cx + 2.2, cy - 4.6)
    ..lineTo(cx + 1.8, cy - 7.4)
    ..lineTo(cx + 4.2, cy - 5.6)
    ..close();
  ctx.drawPath(ear1, earFill);
  final ear2 = Path()
    ..moveTo(cx + 5.4, cy - 5.6)
    ..lineTo(cx + 7.0, cy - 7.6)
    ..lineTo(cx + 7.2, cy - 4.6)
    ..close();
  ctx.drawPath(ear2, earFill);

  // Face — eyes + nose
  final eyePaint = _fill(const Color(0xFF2C6B4A));
  _ellipse(ctx, cx + 3.4, cy - 3, 0.8, 1.0, 0, eyePaint);
  _ellipse(ctx, cx + 6.0, cy - 3, 0.8, 1.0, 0, eyePaint);
  ctx.drawCircle(Offset(cx + 4.8, cy - 1.4), 0.6, _fill(const Color(0xFFD9846E)));

  // Whiskers
  final whisker = _stroke(const Color(0x99FFF0DC), 0.35);
  for (var i = -1; i <= 1; i++) {
    ctx.drawLine(
      Offset(cx + 5.4, cy - 1.4),
      Offset(cx + 10.0, cy - 2.2 + i * 1.4),
      whisker,
    );
  }
}

void _drawRat(Canvas ctx, double t, double ph) {
  final rx = -13.0;
  final ry = kBroomY - 3 + math.sin(t * 2.1 + ph) * 0.5;

  // Tail
  final tail = Path()..moveTo(rx - 3, ry + 1.4)
    ..quadraticBezierTo(
      rx - 8, ry + 3 + math.sin(t * 3) * 1.2,
      rx - 11, ry,
    );
  ctx.drawPath(tail, _stroke(const Color(0xFFC9A0A0), 0.8));

  // Body
  _ellipse(ctx, rx, ry, 3.8, 2.8, -0.1, _fill(const Color(0xFF8C7A66)));
  _ellipse(ctx, rx + 0.4, ry + 0.8, 2.6, 1.6, 0, _fill(const Color(0xFFB5A48C)));

  // Head
  _ellipse(ctx, rx + 3.6, ry - 1, 2.4, 2.0, 0.15, _fill(const Color(0xFF9A876F)));

  // Ear
  ctx.drawCircle(Offset(rx + 2.6, ry - 2.6), 1.3, _fill(const Color(0xFFC2A8A8)));

  // Eye + nose
  ctx.drawCircle(Offset(rx + 4.2, ry - 1.3), 0.6, _fill(const Color(0xFF140E08)));
  ctx.drawCircle(Offset(rx + 5.8, ry - 0.2), 0.5, _fill(const Color(0xFFD9846E)));

  // Whiskers
  final whisker = _stroke(const Color(0x80FFF0DC), 0.3);
  for (var i = -1; i <= 1; i++) {
    ctx.drawLine(
      Offset(rx + 6.0, ry - 0.2),
      Offset(rx + 9.5, ry - 1.0 + i * 1.1),
      whisker,
    );
  }
}

void _drawFloatingBook(Canvas ctx, double t, double ph) {
  final bx = 26 + math.sin(t * 0.9 + ph) * 2;
  final by = -34 + math.sin(t * 1.6 + ph) * 2.5;
  final flip = math.sin(t * 2.6) * 0.35;
  final tilt = -0.2 + math.sin(t * 1.1) * 0.08;

  ctx.save();
  ctx.translate(bx, by);
  ctx.rotate(tilt);

  // Gold glow
  ctx.save();
  final glowRect = Rect.fromCircle(center: Offset.zero, radius: 12);
  final glowGrad = RadialGradient(
    colors: const [Color(0x42E8C87A), Color(0x00E8C87A)],
    stops: const [0.0, 1.0],
  ).createShader(glowRect);
  ctx.drawCircle(
    Offset.zero,
    12,
    Paint()..shader = glowGrad..blendMode = BlendMode.screen,
  );
  ctx.restore();

  // Cover
  final cover = Path()
    ..moveTo(-6, -4)
    ..lineTo(6, -4)
    ..lineTo(6, 4)
    ..lineTo(-6, 4)
    ..close();
  ctx.drawPath(cover, _fill(const Color(0xFF5A2E2E)));

  // Pages — with flip animation on the left half
  final pages = Path()
    ..moveTo(0, -3.4)
    ..quadraticBezierTo(-3, -4.4 - flip * 2, -5.4, -2.8)
    ..lineTo(-5.4, 3.2)
    ..quadraticBezierTo(-3, 2, 0, 3)
    ..quadraticBezierTo(3, 2, 5.4, 3.2)
    ..lineTo(5.4, -2.8)
    ..quadraticBezierTo(3, -4.4 + flip * 2, 0, -3.4)
    ..close();
  ctx.drawPath(pages, _fill(const Color(0xFFF0E4C8)));

  // Spine
  ctx.drawLine(
    const Offset(0, -3.4),
    const Offset(0, 3),
    _stroke(const Color(0xFF7A4A2A), 0.6),
  );

  // Text lines
  final textLine = _stroke(const Color(0x735A3C22), 0.3);
  for (var i = 0; i < 3; i++) {
    ctx.drawLine(
      Offset(-4.4, -1.4 + i * 1.5),
      Offset(-1.0, -1.4 + i * 1.5),
      textLine,
    );
    ctx.drawLine(
      Offset(1.0, -1.4 + i * 1.5),
      Offset(4.4, -1.4 + i * 1.5),
      textLine,
    );
  }

  ctx.restore();
}

void _drawHairBack(Canvas ctx, double cx, double cy, double r, RiderVariant V, double wind) {
  final w = wind * 0.5;
  final fill = _fill(V.hairDark);

  if (V.hairStyle == 'bushy') {
    final lobes = [
      [-r - 3 - w, -2.0, 7.5, 8.0],
      [-r - 1 - w * 0.7, 4.0, 6.5, 7.0],
      [-2.0, -r - 2, 8.0, 6.5],
      [r - 4, -r + 0.5, 6.5, 6.0],
      [-r - 6 - w * 1.4, 2.0, 5.5, 5.5],
      [-r + 1, 9.0, 5.5, 5.0],
    ];
    for (final l in lobes) {
      _ellipse(ctx, cx + l[0], cy + l[1], l[2], l[3], 0, fill);
    }
    final fill2 = _fill(V.hair);
    final top = [
      [-r - 2 - w, -1.0, 6.0, 6.5],
      [-1.0, -r - 1.5, 6.8, 5.4],
    ];
    for (final l in top) {
      _ellipse(ctx, cx + l[0], cy + l[1], l[2], l[3], 0, fill2);
    }
    return;
  }

  if (V.hairStyle == 'sweep') {
    final path = Path()
      ..addArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r + 1.2),
        math.pi * 0.08,
        math.pi * 0.94,
      )
      ..quadraticBezierTo(cx - r - 5 - w, cy + 4, cx - r - 8 - w * 1.6, cy + 1)
      ..quadraticBezierTo(cx - r - 3, cy + 6, cx - r + 1, cy + 7)
      ..close();
    ctx.drawPath(path, fill);
    return;
  }

  // messy — jagged mass with wind-torn points
  final path = Path()
    ..moveTo(cx + r + 0.5, cy - 1)
    ..quadraticBezierTo(cx + r, cy - r - 4, cx, cy - r - 4.5)
    ..quadraticBezierTo(cx - r, cy - r - 3, cx - r - 1.5, cy - 1)
    ..lineTo(cx - r - 5 - w, cy - 3)
    ..lineTo(cx - r - 2, cy + 2)
    ..lineTo(cx - r - 6 - w * 1.3, cy + 3)
    ..lineTo(cx - r - 1, cy + 6)
    ..lineTo(cx - r - 3 - w, cy + 8)
    ..lineTo(cx + r - 2, cy + 5)
    ..close();
  ctx.drawPath(path, fill);
}

void _drawHairFront(Canvas ctx, double cx, double cy, double r, RiderVariant V, double wind) {
  final w = wind * 0.42;
  final fill = _fill(V.hair);

  // Skull cap
  final cap = Path()
    ..moveTo(cx - r - 0.4, cy - 0.5)
    ..quadraticBezierTo(cx - r - 0.4, cy - r - 3, cx, cy - r - 3)
    ..quadraticBezierTo(cx + r + 0.4, cy - r - 3, cx + r + 0.4, cy - 0.5)
    ..quadraticBezierTo(cx + r - 1, cy - 4.5, cx, cy - 5)
    ..quadraticBezierTo(cx - r + 1, cy - 4.5, cx - r - 0.4, cy - 0.5)
    ..close();
  ctx.drawPath(cap, fill);

  if (V.hairStyle == 'messy') {
    final spikes = [
      [-7.5, -5.5, -9 - w, -11 - w, -4.5, -6.5],
      [-4.0, -6.5, -3.5 - w * 0.5, -13 - w, -0.8, -7.0],
      [-0.5, -7.0, 2 + w * 0.6, -12.5 - w, 3.5, -6.6],
      [3.0, -6.6, 7 + w, -11 - w * 1.2, 7.5, -5.0],
      [6.5, -5.0, 10.5 + w * 1.3, -8 - w, 9.0, -2.5],
    ];
    for (final s in spikes) {
      final p = Path()..moveTo(cx + s[0], cy + s[1])
        ..quadraticBezierTo(cx + s[2], cy + s[3], cx + s[4], cy + s[5])
        ..quadraticBezierTo(
          cx + (s[0] + s[4]) / 2,
          cy + (s[1] + s[5]) / 2 + 2.4,
          cx + s[0],
          cy + s[1],
        )
        ..close();
      ctx.drawPath(p, fill);
    }
    final strandPaint = _stroke(V.hair, 1.1);
    for (var i = 0; i < 3; i++) {
      final p = Path()..moveTo(cx - 2 + i * 3, cy - 8)
        ..quadraticBezierTo(
          cx - 8 - w * 1.6 - i,
          cy - 11 - i,
          cx - 13 - w * 2 - i * 1.5,
          cy - 8 - i * 1.5,
        );
      ctx.drawPath(p, strandPaint);
    }
  } else if (V.hairStyle == 'sweep') {
    final p = Path()
      ..moveTo(cx - r - 0.5, cy - 0.5)
      ..quadraticBezierTo(cx - 6, cy - 8, cx - 1, cy - 9)
      ..quadraticBezierTo(cx + 5, cy - 9.5, cx + 8 + w, cy - 6 - w * 0.6)
      ..quadraticBezierTo(cx + 10 + w, cy - 3, cx + r, cy - 1)
      ..quadraticBezierTo(cx + 6, cy - 5.5, cx + 1, cy - 5)
      ..quadraticBezierTo(cx - 4, cy - 4.5, cx - r + 0.5, cy + 0.5)
      ..close();
    ctx.drawPath(p, fill);
    final tail = Path()..moveTo(cx + 6, cy - 7)
      ..quadraticBezierTo(cx + 11 + w, cy - 9 - w, cx + 14 + w * 1.4, cy - 6);
    ctx.drawPath(tail, _stroke(V.hair, 1.0));
  } else {
    // bushy — curls crowding the forehead
    final curls = [
      [-7.0, -6.0, 3.4],
      [-3.4, -8.0, 3.6],
      [0.6, -8.6, 3.6],
      [4.4, -7.4, 3.4],
      [7.6, -4.6, 3.0],
    ];
    for (final c in curls) {
      ctx.drawCircle(Offset(cx + c[0], cy + c[1]), c[2], fill);
    }
    final strokeC = _stroke(withAlpha(V.hairDark, 0.55), 0.6);
    for (final c in curls) {
      final arc = Path()..addArc(
        Rect.fromCircle(center: Offset(cx + c[0], cy + c[1]), radius: c[2] * 0.55),
        math.pi * 0.2,
        math.pi * 1.3,
      );
      ctx.drawPath(arc, strokeC);
    }
  }

  // Sheen
  _ellipse(ctx, cx + 1.2, cy - 7.4, 3.6, 1.3, 0.18,
      _fill(withAlpha(V.hairLight, 0.5)));
}
