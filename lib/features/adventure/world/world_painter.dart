import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'constants.dart';
import 'math_utils.dart';
import 'world_model.dart';
import 'morning.dart';
import 'weather.dart';
import 'companion.dart';
import 'materials.dart';
import 'ornament.dart';
import 'broomrider/br_painter.dart';
import 'broomrider/br_variants.dart';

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
    this.weather = WeatherKind.clear,
    required this.rider,
    this.speed01 = 0.0,
  });

  final WorldData world;
  final AdventurePalette palette;
  final Offset camera;
  final double playerX;
  final double playerY;
  final double time;
  final Size viewportSize;
  final String? nearBookId;
  final WeatherKind weather;
  final RiderVariant rider;

  /// Speed 0..1 (from the screen). Used by the broomrider painter.
  final double speed01;

  /// Screen = world − camera + viewport/2.
  Offset _toScreen(double wx, double wy) => Offset(
        wx - camera.dx + viewportSize.width / 2,
        wy - camera.dy + viewportSize.height / 2,
      );

  @override
  void paint(Canvas canvas, Size size) {
    // Sky + sun + rays (morning.dart)
    drawSky(canvas, size.width, size.height, camera, time, palette);

    // Stars only in dark mode
    if (palette.isDark) {
      drawStars(canvas, size.width, size.height, camera, time);
    }

    // Clouds + birds (morning.dart)
    drawClouds(canvas, size.width, size.height, camera, time, world.clouds);
    drawBirds(canvas, size.width, size.height, camera, time, world.flocks);

    // Ground band
    _drawGround(canvas, size);

    // World objects — books + player drawn with crystals
    _drawBooks(canvas, size);
    _drawPlayer(canvas, size);

    // Floating companion wisp beside the rider
    final riderScreen = _toScreen(playerX, playerY);
    drawCompanion(
      canvas,
      riderScreen.dx,
      riderScreen.dy,
      time,
      nearBookId == null
          ? null
          : NearBook(
              unlocked: true,
              locked: false,
              accent: palette.goldBright,
            ),
    );

    // Weather overlays on top
    drawWeather(canvas, size.width, size.height, time, weather);

    // Frame ornament sits above everything except weather
    drawOrnamentFrame(canvas, size.width, size.height, time, palette);
  }

  // ── Sky gradient ─────────────────────────────────────────────────
  // Four stops, top → horizon, exactly as PAL.*sky0..sky3.

  // ── Clouds ───────────────────────────────────────────────────────
  // Parallax: each cloud's depth drives its screen position, size,
  // opacity and drift. The parallax multiplier matches the web's
  // `speed * 18` and the drift is added to camera.x.

  // ── Birds ────────────────────────────────────────────────────────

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

    // Real broomrider — see broomrider/br_painter.dart.
    // Pass a fixed variant for now; the screen will supply the user's
    // resolved variant once the API wiring lands (Response 4).
    drawBroomrider(
      canvas,
      p.dx,
      p.dy,
      time,
      speed01 * 4,
      speed01,
      variant: rider,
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
