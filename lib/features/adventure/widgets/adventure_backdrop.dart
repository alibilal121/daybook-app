import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../world/constants.dart';
import '../world/morning.dart';
import '../world/ornament.dart';
import '../world/world_model.dart';
import '../world/math_utils.dart';

/// Ambient sky backdrop — same gradient, clouds, birds, and ornament
/// frame the world screen uses. Fills its parent; wrap or stack as needed:
///   Stack(fit: StackFit.expand, children: [AdventureBackdrop(), content])
class AdventureBackdrop extends StatefulWidget {
  const AdventureBackdrop({
    super.key,
    this.dim = 0.0,
    this.showOrnament = true,
  });

  final double dim;
  final bool showOrnament;

  @override
  State<AdventureBackdrop> createState() => _AdventureBackdropState();
}

class _AdventureBackdropState extends State<AdventureBackdrop>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _t = 0;
  late final List<Cloud> _clouds;
  late final List<Flock> _flocks;

  @override
  void initState() {
    super.initState();
    final rng = Mulberry32(0xC0FFEE);
    _clouds = _buildClouds(rng);
    _flocks = _buildFlocks(rng);
    _ticker = createTicker((e) {
      _t = e.inMicroseconds / 1e6;
      if (mounted) setState(() {});
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pal = isDark ? AdventurePalette.dark : AdventurePalette.light;
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: _BackdropPainter(
                pal: pal,
                t: _t,
                clouds: _clouds,
                flocks: _flocks,
                showOrnament: widget.showOrnament,
              ),
            ),
          ),
          if (widget.dim > 0)
            IgnorePointer(
              child: Container(
                color: Colors.black.withValues(alpha: widget.dim * 0.5),
              ),
            ),
        ],
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter({
    required this.pal,
    required this.t,
    required this.clouds,
    required this.flocks,
    required this.showOrnament,
  });
  final AdventurePalette pal;
  final double t;
  final List<Cloud> clouds;
  final List<Flock> flocks;
  final bool showOrnament;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    const cam = Offset.zero;
    drawSky(canvas, size.width, size.height, cam, t, pal);
    if (pal.isDark) {
      drawStars(canvas, size.width, size.height, cam, t);
    } else {
      drawClouds(canvas, size.width, size.height, cam, t, clouds);
      drawBirds(canvas, size.width, size.height, cam, t, flocks);
    }
    if (showOrnament) {
      drawOrnamentFrame(canvas, size.width, size.height, t, pal);
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) =>
      old.t != t || old.pal != pal;
}

List<Cloud> _buildClouds(Mulberry32 rng) {
  const count = 18;
  final clouds = <Cloud>[];
  for (var i = 0; i < count; i++) {
    final depth = rng.next();
    final r = 20 + depth * 34;
    final lobes = <CloudLobe>[];
    final baseN = 3 + (rng.next() * 3).floor();
    var cursor = -(baseN - 1) * r * 0.42;
    for (var k = 0; k < baseN; k++) {
      final edge =
          (k - (baseN - 1) / 2).abs() / math.max(1, (baseN - 1) / 2);
      lobes.add(CloudLobe(
        cursor,
        rng.next() * r * 0.10,
        r * (1.02 - edge * 0.34) * (0.9 + rng.next() * 0.2),
      ));
      cursor += r * (0.62 + rng.next() * 0.26);
    }
    final topN = 2 + (rng.next() * 2).floor();
    for (var k = 0; k < topN; k++) {
      lobes.add(CloudLobe(
        (rng.next() - 0.5) * r * 1.7,
        -r * (0.40 + rng.next() * 0.44),
        r * (0.48 + rng.next() * 0.32),
      ));
    }
    clouds.add(Cloud(
      depth: depth,
      x: rng.next() * 3000,
      y: depth * 900,
      r: r * 1.7,
      speed: 0.05 + depth * 0.26,
      alpha: 0.26 + depth * 0.46,
      warm: rng.next() >= 0.5,
      lobes: lobes,
    ));
  }
  clouds.sort((a, b) => a.depth.compareTo(b.depth));
  return clouds;
}

List<Flock> _buildFlocks(Mulberry32 rng) {
  const count = 6;
  final flocks = <Flock>[];
  for (var i = 0; i < count; i++) {
    final depth = rng.next();
    final n = 4 + (rng.next() * 7).floor();
    final spread = 16 + rng.next() * 12;
    final birds = <Bird>[];
    for (var k = 0; k < n; k++) {
      final rank = (k / 2).ceil();
      final side = k == 0 ? 0 : (k % 2 == 1 ? -1 : 1);
      birds.add(Bird(
        -rank * spread * (1.0 + rng.next() * 0.3),
        side * rank * spread * 0.52 + (rng.next() - 0.5) * 6,
        rng.next() * math.pi * 2,
        7 + rng.next() * 5,
        (0.5 + depth * 0.8) * (0.88 + rng.next() * 0.24),
      ));
    }
    flocks.add(Flock(
      depth: depth,
      x: rng.next() * 2200,
      y: depth * 900,
      speed: 14 + depth * 44,
      birds: birds,
    ));
  }
  flocks.sort((a, b) => a.depth.compareTo(b.depth));
  return flocks;
}
