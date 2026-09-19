import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import 'constants.dart';
import 'world_model.dart';

/// Ported from `engine/morning.js`. Screen-space sky, sun, rays, clouds,
/// birds, stars.
class SunConst {
  static const double fx = 0.78;
  static const double fy = 0.62;
  static const double r  = 42;
}

Offset sunPos(double w, double h) =>
    Offset(w * SunConst.fx, h * SunConst.fy);

/// Sky gradient + atmospheric bloom + god-rays + sun disc.
/// In dark mode: only the gradient.
void drawSky(
  Canvas ctx,
  double w,
  double h,
  Offset cam,
  double t,
  AdventurePalette pal,
) {
  final rect = Rect.fromLTWH(0, 0, w, h);
  final sky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [pal.sky0, pal.sky1, pal.sky2, pal.sky3],
    stops: const [0.00, 0.35, 0.68, 1.00],
  ).createShader(rect);
  ctx.drawRect(rect, Paint()..shader = sky);

  final sun = sunPos(w, h);

  if (!pal.isDark) {
    // Broad atmospheric bloom around the sun
    final sunR = math.max(w, h) * 0.55;
    final bloom = ui.Gradient.radial(
      sun,
      sunR,
      const [
        Color(0xC7FFEEC6), // rgba(255,238,198,0.78)
        Color(0x7AFFDEA6), // rgba(255,222,166,0.48)
        Color(0x2BFFCA86), // rgba(255,202,134,0.17)
        Color(0x00FFC07A),
      ],
      const [0.0, 0.12, 0.40, 1.0],
    );
    ctx.drawRect(rect, Paint()..shader = bloom);
  }

  if (!pal.isDark) {
    // God-rays — 7 beams, offset along the ray normal
    ctx.save();
    ctx.saveLayer(rect, Paint()..blendMode = BlendMode.screen);
    for (var i = 0; i < 7; i++) {
      final a = -math.pi * 0.80 +
          i * 0.155 +
          math.sin(t * 0.05 + i * 1.7) * 0.016;
      final len = math.max(w, h) * 0.95;
      final halfW = 34 + (i % 3) * 26;
      final ex = sun.dx + math.cos(a) * len;
      final ey = sun.dy + math.sin(a) * len;
      final nx = -math.sin(a);
      final ny = math.cos(a);

      final grad = ui.Gradient.linear(
        sun,
        Offset(ex, ey),
        const [
          Color(0x16FFF5D8), // rgba(255,245,216,0.085)
          Color(0x09FFECC4), // rgba(255,236,196,0.034)
          Color(0x00FFECC4),
        ],
        const [0.0, 0.38, 1.0],
      );

      final path = Path()
        ..moveTo(sun.dx + nx * 10, sun.dy + ny * 10)
        ..lineTo(ex + nx * halfW, ey + ny * halfW)
        ..lineTo(ex - nx * halfW, ey - ny * halfW)
        ..lineTo(sun.dx - nx * 10, sun.dy - ny * 10)
        ..close();
      ctx.drawPath(path, Paint()..shader = grad);
    }
    ctx.restore();
    ctx.restore();
  }

  if (!pal.isDark) {
    // Sun disc
    final disc = ui.Gradient.radial(
      sun,
      SunConst.r,
      const [
        Color(0xF5FFFDF0), // rgba(255,253,240,0.96)
        Color(0x9EFFF3C8), // rgba(255,243,200,0.62)
        Color(0x00FFF0BE),
      ],
      const [0.0, 0.42, 1.0],
    );
    ctx.drawCircle(sun, SunConst.r, Paint()..shader = disc);
  }
}

/// Clouds — single union path per cloud, filled once, then clipped and
/// shaded. Rim light picks the sun side.
void drawClouds(
  Canvas ctx,
  double w,
  double h,
  Offset cam,
  double t,
  List<Cloud> clouds,
) {
  final sun = sunPos(w, h);

  for (final c in clouds) {
    final px = ((t * c.speed * 18 + c.x) % (w + 600)) - 300;
    final py = h * 0.20 + (c.y / 900) * h * 0.30;

    if (px + c.r * 3.2 < 0 || px - c.r * 3.2 > w) continue;

    // Union path — one fill, nonzero winding
    final union = Path();
    for (final l in c.lobes) {
      union.addOval(Rect.fromCircle(
        center: Offset(px + l.dx, py + l.dy),
        radius: l.r,
      ));
    }

    ctx.save();
    ctx.drawPath(
      union,
      Paint()
        ..color = (c.warm ? const Color(0xFFFFF7E4) : const Color(0xFFFFFFFF))
            .withValues(alpha: c.alpha),
    );

    // Clip to silhouette for shading
    ctx.clipPath(union);
    final bx = px - c.r * 3.4;
    final by = py - c.r * 2.4;
    final bw = c.r * 6.8;
    final bh = c.r * 4.8;

    // Underside shade
    final shade = ui.Gradient.linear(
      Offset(px, py - c.r * 0.9),
      Offset(px, py + c.r * 1.15),
      const [
        Color(0x0092785E), // rgba(146,120,94,0)
        Color(0x1A92785E), // rgba(146,120,94,0.10)
        Color(0x6B846A52), // rgba(132,106,82,0.42)
      ],
      const [0.0, 0.55, 1.0],
    );
    ctx.drawRect(Rect.fromLTWH(bx, by, bw, bh), Paint()..shader = shade);

    // Rim light on sun side
    final ang = math.atan2(sun.dy - py, sun.dx - px);
    final rl = ui.Gradient.linear(
      Offset(px - math.cos(ang) * c.r * 1.3, py - math.sin(ang) * c.r * 1.3),
      Offset(px + math.cos(ang) * c.r * 1.3, py + math.sin(ang) * c.r * 1.3),
      const [
        Color(0x00FFF6DA),
        Color(0x00FFF6DA),
        Color(0xEBFFFAE8), // rgba(255,250,232,0.92)
      ],
      const [0.0, 0.68, 1.0],
    );
    ctx.drawRect(Rect.fromLTWH(bx, by, bw, bh), Paint()..shader = rl);

    ctx.restore();
  }
}

/// Birds — one continuous stroke through both wings to avoid a seam.
void drawBirds(
  Canvas ctx,
  double w,
  double h,
  Offset cam,
  double t,
  List<Flock> flocks,
) {
  ctx.save();

  for (final f in flocks) {
    final baseX = ((t * f.speed + f.x) % (w + 400)) - 200;
    final baseY = h * 0.18 + (f.y / 900) * h * 0.28;

    for (final b in f.birds) {
      final bx = baseX + b.dx;
      final by = baseY + b.dy + math.sin(t * 0.6 + b.phase) * 4;
      if (bx < -30 || bx > w + 30) continue;

      final flap = math.sin(t * b.speed + b.phase);
      final wing = 4.4 * b.scale;
      final rise = -3.4 * b.scale;
      final fall = 2.4 * b.scale;

      final a = 0.30 + b.scale * 0.46;
      final stroke = Paint()
        ..color = const Color(0xFF3E2C1A).withValues(alpha: a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35 * b.scale
        ..strokeCap = StrokeCap.round;

      final path = Path()
        ..moveTo(bx - wing, by + fall * (0.5 - flap * 0.3))
        ..quadraticBezierTo(
          bx - wing * 0.5,
          by + rise * (0.5 + flap * 0.4),
          bx,
          by,
        )
        ..quadraticBezierTo(
          bx + wing * 0.5,
          by + rise * (0.5 + flap * 0.4),
          bx + wing,
          by + fall * (0.5 - flap * 0.3),
        );
      ctx.drawPath(path, stroke);

      if (b.scale > 0.75) {
        ctx.drawCircle(
          Offset(bx, by),
          1.0 * b.scale,
          Paint()
            ..color = const Color(0xFF3E2C1A)
                .withValues(alpha: math.min(1, a + 0.1)),
        );
      }
    }
  }
  ctx.restore();
}

/// Stars — dark mode only. Deterministic positions, twinkling, parallax.
void drawStars(Canvas ctx, double w, double h, Offset cam, double t) {
  const count = 150;
  final camSX = w * 0.5 - cam.dx * 0.28;
  final camSY = h * 0.5 - cam.dy * 0.28;

  ctx.save();
  for (var i = 0; i < count; i++) {
    final h1 = (math.sin(i * 12.9898) * 43758.5453).abs() % 1;
    final h2 = (math.sin(i * 78.233) * 43758.5453).abs() % 1;
    final h3 = (math.sin(i * 37.719) * 43758.5453).abs() % 1;
    final r = 0.6 + h3 * 1.5;
    final tw = i * 0.7;

    var px = ((h1 * w * 1.6 + camSX) % w);
    if (px < 0) px += w;
    var py = ((h2 * h * 1.6 + camSY) % h);
    if (py < 0) py += h;

    final twinkle = 0.5 + 0.5 * math.sin(t * 1.6 + tw);
    final alpha = (0.35 + 0.65 * twinkle).clamp(0.0, 1.0);

    ctx.drawCircle(
      Offset(px, py),
      r,
      Paint()..color = const Color(0xFFF0E4C8).withValues(alpha: alpha),
    );

    if (r > 1.6) {
      final crossPaint = Paint()
        ..color = const Color(0xFFF0E4C8).withValues(alpha: alpha * 0.35)
        ..strokeWidth = 0.6
        ..strokeCap = StrokeCap.round;
      ctx.drawLine(Offset(px - 4, py), Offset(px + 4, py), crossPaint);
      ctx.drawLine(Offset(px, py - 4), Offset(px, py + 4), crossPaint);
    }
  }
  ctx.restore();
}
