import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import 'constants.dart';
import 'world_model.dart';
import 'morning.dart';
import 'weather.dart';
import 'grimoire.dart';
import 'ornament.dart';
import 'broomrider/br_painter.dart';
import 'broomrider/br_variants.dart';

/// Per-frame world state, mutated in place by the render loop.
///
/// The screen calls [publish] once per tick after updating these
/// fields; [WorldPainter] is constructed with `repaint: frame` so Flutter
/// repaints the canvas directly off that notification instead of rebuilding
/// the widget tree every frame.
class WorldFrame extends ChangeNotifier {
  double px = 0;
  double py = 0;
  double vx = 0;
  double vy = 0;
  Offset cam = Offset.zero;
  double time = 0;
  String? nearBookId;

  /// Speed 0..1, used by the broomrider painter.
  double speed01 = 0;

  /// Called once per tick after this frame's fields are updated, to push
  /// a repaint to whatever [WorldPainter] is listening.
  void publish() => notifyListeners();
}

/// The `CustomPainter` that draws the Adventure world.
class WorldPainter extends CustomPainter {
  WorldPainter({
    required this.world,
    required this.palette,
    required this.viewportSize,
    this.weather = WeatherKind.clear,
    required this.rider,
    required this.frame,
    this.chosenMaterial,
    this.chosenGates = const [],
    this.currentGateId,
  }) : super(repaint: frame);

  final WorldData world;
  final AdventurePalette palette;
  final Size viewportSize;
  final WeatherKind weather;
  final RiderVariant rider;
  final WorldFrame frame;

  /// Id of the book that has a journey road attached.
  final String? chosenMaterial;

  /// The merged gate list for [chosenMaterial].
  final List<WorldGate> chosenGates;

  /// Lesson id of the current gate.
  final String? currentGateId;

  static const double _riderScaleDivisor = 620;
  static const double _riderScaleMin = 0.5;
  static const double _riderScaleMax = 0.72;


  // Dashed path.
  static const double _dashLen = 12;
  static const double _dashGap = 10;

  /// Screen = world − camera + viewport/2.
  Offset _toScreen(double wx, double wy) => Offset(
        wx - frame.cam.dx + viewportSize.width / 2,
        wy - frame.cam.dy + viewportSize.height / 2,
      );

  Offset _gateScreenPos(WorldBook book, int i) => _toScreen(
        book.x + AdventureGateGeom.startX + i * AdventureGateGeom.spacingFor(viewportSize.width),
        book.y + math.sin(i / AdventureGateGeom.wavePer) * AdventureGateGeom.waveAmp,
      );

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final entrySaveCount = canvas.getSaveCount();
    try {
      _paint(canvas, size);
    } catch (e, st) {
      canvas.restoreToCount(entrySaveCount);
      // A CustomPainter exception is otherwise reported to FlutterError
      // and the frame just renders whatever was drawn before the throw —
      // easy to mistake for "nothing paints" with no visible cause. Make
      // it loud instead: log it and draw the error directly on the canvas
      // so it shows up even without console access.
      debugPrint('WorldPainter paint error: $e\n$st');
      _drawErrorOverlay(canvas, size, e);
      return;
    }
    canvas.restoreToCount(entrySaveCount);
  }

  void _drawErrorOverlay(Canvas canvas, Size size, Object error) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFF8FB8D8),
    );
    final tp = TextPainter(
      text: TextSpan(
        text: 'World paint error:\n$error',
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width - 32);
    tp.paint(canvas, const Offset(16, 60));
  }

  void _paint(Canvas canvas, Size size) {
    // Sky + sun + rays (morning.dart)
    drawSky(canvas, size.width, size.height, frame.cam, frame.time, palette);

    if (palette.isDark) {
      drawStars(canvas, size.width, size.height, frame.cam, frame.time);
    } else {
      drawClouds(canvas, size.width, size.height, frame.cam, frame.time, world.clouds);
      drawBirds(canvas, size.width, size.height, frame.cam, frame.time, world.flocks);
    }

    _drawBooks(canvas, size);
    _drawPlayer(canvas, size);

    drawWeather(canvas, size.width, size.height, frame.time, weather);
    drawOrnamentFrame(canvas, size.width, size.height, frame.time, palette);
  }

  // ── Books ────────────────────────────────────────────────────────
  void _drawBooks(Canvas canvas, Size size) {
    for (final book in world.books) {
      final bob = math.sin(frame.time * 1.4 + book.bob) * 10;
      final p = _toScreen(book.x, book.y + bob);

      // Two culls, OR'd — matches React. The cube can be off-screen while
      // the road it owns is still on-screen, so a single cube cull would
      // hide the whole gate path when the player stands on a later gate.
      final hasRoad = book.id == chosenMaterial && chosenGates.isNotEmpty;
      final cubeOnScreen = !(p.dx < -300 ||
          p.dx > size.width + 300 ||
          p.dy < -320 ||
          p.dy > size.height + 320);
      final roadEndX = hasRoad
          ? p.dx + AdventureGateGeom.startX + chosenGates.length * AdventureGateGeom.spacingFor(viewportSize.width)
          : p.dx;
      final roadOnScreen =
          hasRoad && !(roadEndX < -120 || p.dx > size.width + 120);

      if (!cubeOnScreen && !roadOnScreen) {
        continue;
      }

      final near = book.id == frame.nearBookId;
      final hot = near ? 1.0 : 0.0;

      canvas.save();
      canvas.translate(p.dx, p.dy);
      drawGrimoire(
        canvas,
        90,
        140,
        frame.time,
        accent: book.accent,
        hot: hot,
        locked: book.locked,
        current: book.current,
        pal: palette,
      );
      canvas.restore();

      // Title strip below the crystal
      if (book.title != null && book.title!.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(
            text: book.title,
            style: TextStyle(
              color: palette.parchment,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: 200);
        tp.paint(canvas, Offset(p.dx - tp.width / 2, p.dy + 48));
      }

      // Journey road — only for the chosen book, only when gates exist.
      if (book.id == chosenMaterial && chosenGates.isNotEmpty) {
        _drawRoad(canvas, size, book);
      }
    }
  }

  // ── Journey road ─────────────────────────────────────────────────
  void _drawRoad(Canvas canvas, Size size, WorldBook book) {
    final gateR = AdventureGateGeom.radiusFor(size.width);

    // 1. Dashed path through all gates.
    final path = Path();
    for (var i = 0; i < chosenGates.length; i++) {
      final p = _gateScreenPos(book, i);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    _drawDashedPath(
      canvas,
      path,
      Paint()
        ..color = const Color.fromRGBO(184, 134, 47, 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // 2. Each gate pin.
    for (var i = 0; i < chosenGates.length; i++) {
      final gate = chosenGates[i];
      final p = _gateScreenPos(book, i);

      if (p.dx < -60 || p.dx > size.width + 60) continue;

      final isCurrent = gate.lessonId == currentGateId;
      final isPassed = gate.passed;
      final isLocked = !gate.unlocked && !gate.passed;

      final Color fill;
      final Color stroke;
      final double strokeWidth;
      if (isPassed) {
        fill = const Color(0xFF4E9C89);
        stroke = const Color(0xFF8FD3BC);
        strokeWidth = 2.0;
      } else if (isCurrent) {
        fill = const Color(0xFFF7E3B0);
        stroke = const Color(0xFFC4765A);
        strokeWidth = 3.5;
      } else if (isLocked) {
        fill = const Color.fromRGBO(20, 18, 40, 0.9);
        stroke = const Color.fromRGBO(232, 200, 122, 0.28);
        strokeWidth = 2.0;
      } else {
        fill = const Color(0xFFFFFDF6);
        stroke = const Color.fromRGBO(184, 134, 47, 0.75);
        strokeWidth = 2.0;
      }

      // Halo on the current gate.
      if (isCurrent) {
        final haloR = gateR * 3.4;
        final halo = ui.Gradient.radial(
          p,
          haloR,
          const [
            Color.fromRGBO(247, 227, 176, 0.9),
            Color.fromRGBO(247, 227, 176, 0.4),
            Color.fromRGBO(247, 227, 176, 0.0),
          ],
          const [0.0, 0.55, 1.0],
        );
        canvas.drawCircle(p, haloR, Paint()..shader = halo);
      }

      // Tail (drawn first so the circle covers the join).
      final tail = Path()
        ..moveTo(p.dx - AdventureGateGeom.tailHalfWidth,
            p.dy + gateR - 3)
        ..lineTo(p.dx, p.dy + gateR + AdventureGateGeom.tailHeight)
        ..lineTo(p.dx + AdventureGateGeom.tailHalfWidth,
            p.dy + gateR - 3)
        ..close();
      canvas.drawPath(tail, Paint()..color = fill);
      canvas.drawPath(
        tail,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = isCurrent ? 2.2 : 1.4,
      );

      // Circle.
      canvas.drawCircle(p, gateR, Paint()..color = fill);
      canvas.drawCircle(
        p,
        gateR,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );

      // Icon.
      if (isPassed) {
        final check = Path()
          ..moveTo(p.dx - 7, p.dy + 1)
          ..lineTo(p.dx - 1, p.dy + 7)
          ..lineTo(p.dx + 8, p.dy - 5);
        canvas.drawPath(
          check,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      } else if (isLocked) {
        final shackle = Path()
          ..addArc(
            Rect.fromCircle(center: Offset(p.dx, p.dy - 3), radius: 4),
            math.pi,
            math.pi,
          );
        canvas.drawPath(
          shackle,
          Paint()
            ..color = const Color.fromRGBO(232, 200, 122, 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
        canvas.drawRect(
          Rect.fromLTWH(p.dx - 5, p.dy, 10, 8),
          Paint()..color = const Color.fromRGBO(232, 200, 122, 0.6),
        );
      } else {
        final numberColor = isCurrent
            ? const Color(0xFF1B1410)
            : const Color(0xFF241A0E);
        final tp = TextPainter(
          text: TextSpan(
            text: '${gate.index}',
            style: TextStyle(
              fontSize: AdventureGateGeom.numberFontSize,
              fontWeight: FontWeight.w700,
              color: numberColor,
              fontFamily: 'serif',
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(p.dx - tp.width / 2, p.dy - tp.height / 2));
      }

      // Label under the pin.
      final label = gate.titleEn.isNotEmpty ? gate.titleEn : gate.titleAr;
      if (label.isNotEmpty) {
        final short = label.length > AdventureGateGeom.labelMaxChars
          ? label.substring(0, AdventureGateGeom.labelMaxChars)
          : label;
        final labelColor = isLocked
            ? const Color.fromRGBO(60, 50, 90, 0.4)
            : const Color.fromRGBO(60, 50, 90, 0.75);
        final labelTp = TextPainter(
          text: TextSpan(
            text: short,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        labelTp.paint(
          canvas,
          Offset(p.dx - labelTp.width / 2,
              p.dy + gateR + AdventureGateGeom.tailHeight + AdventureGateGeom.labelGapBelowTail),
        );
      }
    }
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + _dashLen, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + _dashGap;
      }
    }
  }

  // ── Player ───────────────────────────────────────────────────────
  void _drawPlayer(Canvas canvas, Size size) {
    final p = _toScreen(frame.px, frame.py);
    final s = (viewportSize.shortestSide / _riderScaleDivisor)
        .clamp(_riderScaleMin, _riderScaleMax);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(p.dx, p.dy + 34 * s),
        width: 44 * s,
        height: 12 * s,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    final trail = <Offset>[];
    for (var i = 0; i < 6; i++) {
      trail.add(Offset(-16.0 - i * 2, 4 + math.sin(frame.time + i * 0.4) * 1.5));
    }

    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(s, s);
    drawBroomrider(
      canvas,
      0,
      0,
      frame.time,
      0,
      frame.speed01,
      trail: trail,
      variant: rider,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant WorldPainter old) => false;
}
