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
  // TODO: port from broomrider.js:268-298
  if (sp < 0.05) return;
  final p = _stroke(_goldBright.withValues(alpha: 0.3 * sp), 1.2);
  for (var i = 0; i < trail.length - 1; i++) {
    ctx.drawLine(trail[i], trail[i + 1], p);
  }
}

void _drawAura(Canvas ctx, double x, double y, double t, double ph, double sp) {
  // TODO: port from broomrider.js:299-314
  if (sp < 0.05) return;
  ctx.drawCircle(
    Offset(x, y - 20),
    40 + math.sin(t * 2 + ph) * 4,
    Paint()
      ..color = _goldBright.withValues(alpha: 0.10 * sp)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
  );
}

void _drawMotes(Canvas ctx, double x, double y, double t) {
  // TODO: port from broomrider.js:315-335
  for (var i = 0; i < 6; i++) {
    final a = t * 0.6 + i * 1.05;
    final r = 30 + (i % 3) * 20;
    ctx.drawCircle(
      Offset(x + math.cos(a) * r, y - 30 + math.sin(a * 1.3) * r * 0.4),
      1.2,
      _fill(const Color(0xFFE8C87A).withValues(alpha: 0.4)),
    );
  }
}

void _drawLeg(Canvas ctx, int side, RiderVariant V, double t, double ph) {
  // TODO: port from broomrider.js:486-530
  final p = _stroke(darken(V.robe, 20), 3.0);
  final sway = math.sin(t * 2 + ph + side * 0.5) * 2;
  ctx.drawLine(
    Offset(side * 3, kHipY),
    Offset(side * 5 + sway, kBroomY - 2),
    p,
  );
}

void _drawArm(Canvas ctx, int side, Offset hand, RiderVariant V, double t, double ph) {
  // TODO: port from broomrider.js:531-606
  final p = _stroke(darken(V.robe, 10), 2.6);
  ctx.drawLine(Offset(side * 3, kShoulderY + kHipY), hand, p);
}

void _drawRobe(Canvas ctx, RiderVariant V, double wind) {
  // TODO: port from broomrider.js:607-699
  final body = Path()
    ..moveTo(-5, kShoulderY + kHipY)
    ..lineTo(5, kShoulderY + kHipY)
    ..lineTo(7 + wind * 0.3, kHipY + 6)
    ..lineTo(-7 + wind * 0.3, kHipY + 6)
    ..close();
  ctx.drawPath(body, _fill(V.robe));
}

void _drawScarfWrap(Canvas ctx, RiderVariant V) {
  // TODO: port from broomrider.js:700-723
  _ellipse(ctx, 0, kShoulderY + kHipY + 2, 5.5, 2.5, 0, _fill(V.scarfA));
}

void _drawScarfTail(Canvas ctx, RiderVariant V, double t, double ph, double sp, double lean, double lift) {
  // TODO: port from broomrider.js:724-806
  final tail = Path()..moveTo(-4, kShoulderY + kHipY + 4)
    ..quadraticBezierTo(-14 - sp * 4, kHipY - lift * 3, -20 - sp * 8, kHipY + 4);
  ctx.drawPath(tail, _stroke(V.scarfA, 2.2));
}

void _drawWand(Canvas ctx, Offset hand, double t, double ph, double sp) {
  // TODO: port from broomrider.js:1193-1256
  ctx.drawLine(hand, hand + const Offset(12, -6), _stroke(const Color(0xFF5E3C22), 1.5));
  ctx.drawCircle(
    hand + const Offset(12, -6),
    3,
    Paint()
      ..color = _goldBright
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );
}

void _drawOwl(Canvas ctx, double t, double sp) {
  // TODO: port from broomrider.js:1257-1371
  final bx = -32.0 + math.sin(t * 0.6) * 3;
  final by = -26.0 + math.cos(t * 0.9) * 2;
  ctx.drawCircle(Offset(bx, by), 4, _fill(const Color(0xFF6B4226)));
  ctx.drawCircle(Offset(bx - 1.3, by - 1), 0.8, _fill(const Color(0xFFFFE082)));
  ctx.drawCircle(Offset(bx + 1.3, by - 1), 0.8, _fill(const Color(0xFFFFE082)));
}

void _drawCat(Canvas ctx, double t, double ph) {
  // TODO: port from broomrider.js:1372-1443
  ctx.drawCircle(Offset(-30, -8), 4, _fill(const Color(0xFF8B5A2B)));
  ctx.drawCircle(Offset(-30, -8), 4, _fill(const Color(0xFF8B5A2B)));
}

void _drawRat(Canvas ctx, double t, double ph) {
  // TODO: port from broomrider.js:1444-1496
  ctx.drawCircle(Offset(-28, -6), 3, _fill(const Color(0xFF9E9E9E)));
}

void _drawFloatingBook(Canvas ctx, double t, double ph) {
  // TODO: port from broomrider.js:1497+
  final bx = 20.0 + math.sin(t * 0.7) * 2;
  final by = -34.0 + math.cos(t * 0.5) * 2;
  ctx.drawRect(
    Rect.fromCenter(center: Offset(bx, by), width: 10, height: 13),
    _fill(const Color(0xFF7A5518)),
  );
}

void _drawHairBack(Canvas ctx, double cx, double cy, double r, RiderVariant V, double wind) {
  // TODO: port from broomrider.js:1052-1105
  final w = wind * 0.5;
  final hair = Path()
    ..addOval(Rect.fromCircle(center: Offset(cx - 1, cy - 1), radius: r * 1.05));
  ctx.drawPath(hair, _fill(V.hairDark));
  // wind tufts
  ctx.drawPath(
    Path()..moveTo(cx - r, cy)..quadraticBezierTo(cx - r - 4 - w, cy - 3, cx - r - 6 - w, cy + 3),
    _stroke(V.hairDark, 1.5),
  );
}

void _drawHairFront(Canvas ctx, double cx, double cy, double r, RiderVariant V, double wind) {
  // TODO: port from broomrider.js:1106-1192
  final w = wind * 0.3;
  final fringe = Path()
    ..moveTo(cx - r - 0.5, cy - 2)
    ..quadraticBezierTo(cx - r, cy - r - 2, cx, cy - r - 2)
    ..quadraticBezierTo(cx + r, cy - r - 2, cx + r + 0.5, cy - 2)
    ..quadraticBezierTo(cx + r - 1, cy - 5 + w * 0.2, cx + 2, cy - 5)
    ..quadraticBezierTo(cx - 3, cy - 4.5 - w * 0.2, cx - r + 1, cy - 3.5)
    ..close();
  ctx.drawPath(fringe, _fill(V.hair));
}
