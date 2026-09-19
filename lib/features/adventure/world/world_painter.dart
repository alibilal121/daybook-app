import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'constants.dart';
import 'math_utils.dart';
import 'world_model.dart';

/// The `CustomPainter` that draws the Adventure world.
///
/// Ported from the canvas 2D calls in `AdventureWorld.jsx`. Every call
/// here has a 1:1 counterpart in the web engine:
///   ctx.fillRect         → canvas.drawRect
///   ctx.beginPath/arc    → Path()..addOval
///   ctx.createLinearGrad → ui.Gradient.linear / LinearGradient
///   ctx.fillText         → TextPainter.paint
///   ctx.save()/restore   → canvas.save()/restore
///
/// Note on shadows: web uses ctx.shadowBlur; Flutter uses a blur
/// ImageFilter. Where the web relies on shadowBlur for a soft glow, we
/// draw a blurred circle behind the shape instead.
class WorldPainter extends CustomPainter {
  WorldPainter({
    required this.world,
    required this.palette,
    required this.camera,
    required this.playerX,
    required this.playerY,
    required this.time,
    required this.viewportSize,
    required this.nearBookId,
  });

  final WorldData world;
  final AdventurePalette palette;
  final Offset camera;
  final double playerX;
  final double playerY;
  final double time;
  final Size viewportSize;
  final String? nearBookId;

  /// Screen = world − camera + viewport/2.
  Offset _toScreen(double wx, double wy) => Offset(
        wx - camera.dx + viewportSize.width / 2,
        wy - camera.dy + viewportSize.height / 2,
      );

  @override
  void paint(Canvas canvas, Size size) {
    _drawSky(canvas, size);
    _drawClouds(canvas, size);
    _drawFlocks(canvas, size);
    _drawGround(canvas, size);
    _drawBooks(canvas, size);
    _drawPlayer(canvas, size);
  }

  // ── Sky gradient ─────────────────────────────────────────────────
  // Four stops, top → horizon, exactly as PAL.*sky0..sky3.
  void _drawSky(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [palette.sky0, palette.sky1, palette.sky2, palette.sky3],
      stops: const [0.0, 0.42, 0.72, 1.0],
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  // ── Clouds ───────────────────────────────────────────────────────
  // Parallax: each cloud's depth drives its screen position, size,
  // opacity and drift. The parallax multiplier matches the web's
  // `speed * 18` and the drift is added to camera.x.
  void _drawClouds(Canvas canvas, Size size) {
    final horizon = size.height * 0.62;
    for (final c in world.clouds) {
      // Map cloud.y (0..900) to sky band above the horizon.
      final skyBand = horizon * (c.y / 900);
      final drift = time * c.speed * 18;
      final px = ((c.x - camera.dx * (0.15 + c.depth * 0.35) - drift) %
              (world.width + size.width + 400)) -
          200;
      final py = skyBand;

      final cx = px;
      final cy = py;

      // Cloud base color: white or warm parchment depending on tone.
      final base = c.warm
          ? (palette.isDark
              ? const Color(0xFF3A2A5A)
              : const Color(0xFFFFF4E0))
          : (palette.isDark
              ? const Color(0xFF1F2A4A)
              : const Color(0xFFFFFFFF));

      final paint = Paint()
        ..color = base.withValues(alpha: c.alpha);

      for (final lobe in c.lobes) {
        final r = lobe.r;
        final x = cx + lobe.dx - r;
        final y = cy + lobe.dy - r;
        canvas.drawOval(
          Rect.fromLTWH(x, y, r * 2, r * 2),
          paint,
        );
      }
    }
  }

  // ── Birds ────────────────────────────────────────────────────────
  void _drawFlocks(Canvas canvas, Size size) {
    final horizon = size.height * 0.62;
    final inkColor = palette.isDark
        ? palette.gold.withValues(alpha: 0.55)
        : const Color(0xFF3B2A17).withValues(alpha: 0.48);
    final paint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    for (final flock in world.flocks) {
      final skyBand = horizon * (flock.y / 900);
      final drift = time * flock.speed;
      final baseX = ((flock.x - camera.dx * (0.2 + flock.depth * 0.5) - drift) %
              (world.width + size.width + 400)) -
          200;
      final baseY = skyBand;

      for (final b in flock.birds) {
        final flap = math.sin(time * b.speed + b.phase);
        final bx = baseX + b.dx;
        final by = baseY + b.dy + flap * 2;
        final s = b.scale * 4;

        final path = Path()
          ..moveTo(bx - s, by)
          ..quadraticBezierTo(bx - s * 0.4, by - s * 0.6, bx, by)
          ..quadraticBezierTo(bx + s * 0.4, by - s * 0.6, bx + s, by);
        canvas.drawPath(path, paint);
      }
    }
  }

  // ── Ground ───────────────────────────────────────────────────────
  // A simple warm haze band at the horizon; the full ground treatment
  // is part of broomrider.js and gets ported later.
  void _drawGround(Canvas canvas, Size size) {
    final horizon = size.height * 0.62;
    final rect = Rect.fromLTWH(0, horizon, size.width, size.height - horizon);
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        palette.sky3.withValues(alpha: 0.9),
        palette.isDark
            ? const Color(0xFF120A1E)
            : const Color(0xFFC89452),
      ],
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  // ── Books ────────────────────────────────────────────────────────
  // Floating cubes. Bob with sin, glow when player is near, lock icon
  // when locked. Matches the web's book rendering in spirit; the ornate
  // cover detail is a later port.
  void _drawBooks(Canvas canvas, Size size) {
    for (final book in world.books) {
      final bob = math.sin(time * 1.4 + book.bob) * 10;
      final p = _toScreen(book.x, book.y + bob);

      if (p.dx < -200 ||
          p.dx > size.width + 200 ||
          p.dy < -200 ||
          p.dy > size.height + 200) {
        continue;
      }

      final near = book.id == nearBookId;
      final glow = near ? 1.0 : 0.0;

      // Glow halo
      if (glow > 0) {
        canvas.drawCircle(
          p,
          90,
          Paint()
            ..color = palette.goldBright.withValues(alpha: 0.18 * glow)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
        );
      }

      // Cube — simple 3D-illusion: front face + top face + side face.
      const w = 80.0, h = 100.0, d = 26.0;
      final front = Rect.fromLTWH(p.dx - w / 2, p.dy - h / 2, w, h);

      final frontPaint = Paint()..color = book.locked
          ? book.accent.withValues(alpha: 0.35)
          : book.accent;

      // Top face
      final topPath = Path()
        ..moveTo(front.left, front.top)
        ..lineTo(front.left + d, front.top - d)
        ..lineTo(front.right + d, front.top - d)
        ..lineTo(front.right, front.top)
        ..close();
      canvas.drawPath(
        topPath,
        Paint()..color = Color.lerp(book.accent, Colors.white, 0.35)!
            .withValues(alpha: book.locked ? 0.35 : 1.0),
      );

      // Side face
      final sidePath = Path()
        ..moveTo(front.right, front.top)
        ..lineTo(front.right + d, front.top - d)
        ..lineTo(front.right + d, front.bottom - d)
        ..lineTo(front.right, front.bottom)
        ..close();
      canvas.drawPath(
        sidePath,
        Paint()..color = Color.lerp(book.accent, Colors.black, 0.25)!
            .withValues(alpha: book.locked ? 0.35 : 1.0),
      );

      // Front face
      canvas.drawRect(front, frontPaint);

      // Gold edge outline
      canvas.drawRect(
        front,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = palette.gold.withValues(alpha: book.locked ? 0.4 : 0.9),
      );

      // Lock indicator
      if (book.locked) {
        canvas.drawCircle(
          Offset(p.dx, p.dy),
          10,
          Paint()..color = Colors.black.withValues(alpha: 0.35),
        );
      }

      // Title strip beneath the cube
      if (book.title != null && book.title!.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(
            text: book.title,
            style: TextStyle(
              color: palette.isDark
                  ? palette.parchment
                  : palette.parchment,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: 200);
        tp.paint(canvas, Offset(p.dx - tp.width / 2, front.bottom + 12));
      }
    }
  }

  // ── Player ───────────────────────────────────────────────────────
  // Placeholder silhouette. Replaced with the real broomrider once
  // `broomrider.js` is ported.
  void _drawPlayer(Canvas canvas, Size size) {
    final p = _toScreen(playerX, playerY);

    // Shadow ellipse on ground
    canvas.drawOval(
      Rect.fromCenter(center: Offset(p.dx, p.dy + 34), width: 44, height: 12),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    // Body — a simple cloak silhouette
    final bodyPath = Path()
      ..moveTo(p.dx, p.dy - 22)
      ..lineTo(p.dx - 14, p.dy + 30)
      ..lineTo(p.dx + 14, p.dy + 30)
      ..close();
    canvas.drawPath(
      bodyPath,
      Paint()..color = palette.isDark
          ? const Color(0xFF4A7AB5)
          : const Color(0xFF3E6B9E),
    );

    // Head
    canvas.drawCircle(
      Offset(p.dx, p.dy - 30),
      10,
      Paint()..color = const Color(0xFFEFC098),
    );

    // Broom — diagonal line
    final broomPaint = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF7A5518);
    canvas.drawLine(
      Offset(p.dx - 22, p.dy + 20),
      Offset(p.dx + 22, p.dy - 20),
      broomPaint,
    );

    // Gold sparkle trail when moving
    // (trail state lives in the screen; here we just draw a soft halo)
    canvas.drawCircle(
      Offset(p.dx, p.dy - 20),
      3,
      Paint()..color = palette.goldBright,
    );
  }

  @override
  bool shouldRepaint(covariant WorldPainter old) =>
      old.time != time ||
      old.camera != camera ||
      old.playerX != playerX ||
      old.playerY != playerY ||
      old.nearBookId != nearBookId ||
      old.palette != palette;
}
