import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Lightweight confetti painter — no external dependencies.
class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({
    super.key,
    this.active = true,
    this.pieceCount = 60,
    this.duration = const Duration(milliseconds: 2200),
  });
  final bool active;
  final int pieceCount;
  final Duration duration;

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late List<_Piece> _pieces;
  final _rand = math.Random();

  static const _colors = [
    Color(0xFFFDCB6E),
    Color(0xFF7A5AF8),
    Color(0xFF2B6E63),
    Color(0xFF3E9AD8),
    Color(0xFFE8A33D),
    Color(0xFFFF7675),
    Color(0xFF00B894),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    _pieces = List.generate(widget.pieceCount, (_) => _Piece.random(_rand));
    if (widget.active) _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) => CustomPaint(
          size: MediaQuery.of(context).size,
          painter: _ConfettiPainter(_pieces, _ctrl.value, _colors),
        ),
      ),
    );
  }
}

class _Piece {
  _Piece({
    required this.xStart,
    required this.yStart,
    required this.vx,
    required this.vy,
    required this.rotation,
    required this.rotationSpeed,
    required this.size,
    required this.colorIndex,
  });

  factory _Piece.random(math.Random r) {
    // Start above screen top
    return _Piece(
      xStart: r.nextDouble(),
      yStart: -0.1 - r.nextDouble() * 0.2,
      vx: (r.nextDouble() - 0.5) * 0.4,
      vy: 0.6 + r.nextDouble() * 0.5,
      rotation: r.nextDouble() * math.pi * 2,
      rotationSpeed: (r.nextDouble() - 0.5) * 6,
      size: 6 + r.nextDouble() * 8,
      colorIndex: r.nextInt(7),
    );
  }
  final double xStart;
  final double yStart;
  final double vx;
  final double vy;
  final double rotation;
  final double rotationSpeed;
  final double size;
  final int colorIndex;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.progress, this.colors);
  final List<_Piece> pieces;
  final double progress;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final t = progress;
      final x = (p.xStart + p.vx * t) * size.width;
      final y = (p.yStart + p.vy * t) * size.height;

      // Fade out near the end
      final alpha = (1 - t * 0.7).clamp(0.0, 1.0);
      final color = colors[p.colorIndex].withValues(alpha: alpha);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotation + p.rotationSpeed * t);

      final paint = Paint()..color = color;
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: p.size,
          height: p.size * 0.5,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}
