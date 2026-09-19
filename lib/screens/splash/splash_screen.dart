import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Animated boot splash.
///
/// Plays a two-second reveal of the Daybook mark, then holds until the
/// boot gate says the app is ready. The parent handles the cross-fade.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onAnimationComplete,
    this.holdUntilReady = false,
  });

  /// Fires once the animation completes. Parent sets `_splashDone = true`.
  final VoidCallback onAnimationComplete;

  /// When true, the animation completes but the last frame holds —
  /// used when the app isn't ready yet.
  final bool holdUntilReady;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _ctrl.forward().whenComplete(() {
      widget.onAnimationComplete();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.1,
          colors: isDark
              ? const [
                  Color(0xFF14201C), // slightly lifted pine
                  Color(0xFF0C1311), // deep pine
                ]
              : const [
                  Color(0xFF35786C), // lifted pine
                  Color(0xFF2B6E63), // pine
                ],
        ),
      ),
      child: Center(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            return _SplashContent(progress: _ctrl.value);
          },
        ),
      ),
    );
  }
}

class _SplashContent extends StatelessWidget {
  const _SplashContent({required this.progress});
  final double progress;

  /// Total timeline in ms. Segment boundaries are expressed as fractions
  /// of the 2200 ms total.
  static const _bgEnd = 0.10; // 220 ms
  static const _glowEnd = 0.22; // 480 ms
  static const _markEnd = 0.52; // 1140 ms
  static const _wordEnd = 0.70; // 1540 ms
  static const _lineEnd = 0.82; // 1800 ms
  static const _arEnd = 0.92; // 2020 ms
  static const _sparkleEnd = 1.00; // 2200 ms

  double _seg(double start, double end) =>
      ((progress - start) / (end - start)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final bgOpacity = _seg(0.0, _bgEnd);
    final glowOpacity = _seg(_bgEnd, _glowEnd);
    final markProgress = _seg(_glowEnd, _markEnd);
    final wordProgress = _seg(_markEnd, _wordEnd);
    final lineProgress = _seg(_wordEnd, _lineEnd);
    final arProgress = _seg(_lineEnd, _arEnd);
    final sparkleProgress = _seg(_lineEnd, _sparkleEnd);

    return Opacity(
      opacity: bgOpacity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Mark with glow
          SizedBox(
            width: 140,
            height: 140,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Glow behind the mark
                Opacity(
                  opacity: glowOpacity * 0.9,
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFE8C87A).withValues(alpha: 0.32),
                          const Color(0xFFE8C87A).withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                // The mark itself
                Transform.scale(
                  scale: 0.85 + markProgress * 0.15,
                  child: Opacity(
                    opacity: markProgress,
                    child: CustomPaint(
                      size: const Size(120, 120),
                      painter: _DaybookMarkPainter(
                        sparkleProgress: sparkleProgress,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Wordmark
          Transform.translate(
            offset: Offset(0, (1 - wordProgress) * 8),
            child: Opacity(
              opacity: wordProgress,
              child: const Text(
                'Daybook',
                style: TextStyle(
                  fontFamily: 'Rubik',
                  fontSize: 34,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 8,
                  color: Color(0xFFF7E3B0),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Gold divider line
          SizedBox(
            width: 120,
            height: 1,
            child: Align(
              alignment: Alignment.center,
              child: AnimatedFractionallySizedBox(
                // Draws left-to-right
                widthFactor: lineProgress,
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFE8C87A).withValues(alpha: 0.0),
                        const Color(0xFFE8C87A),
                        const Color(0xFFE8C87A).withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Arabic subtitle
          Opacity(
            opacity: arProgress,
            child: const Text(
              'دفتر اليوم',
              style: TextStyle(
                fontFamily: 'Rubik',
                fontSize: 15,
                fontWeight: FontWeight.w400,
                letterSpacing: 1.2,
                color: Color(0x99E8C87A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Same as AnimatedFractionallySizedBox but driven by our own progress,
/// not a widget-level AnimationController.
class AnimatedFractionallySizedBox extends StatelessWidget {
  const AnimatedFractionallySizedBox({
    super.key,
    required this.widthFactor,
    required this.alignment,
    required this.child,
  });
  final double widthFactor;
  final AlignmentGeometry alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: alignment,
      child: child,
    );
  }
}

/// Hand-drawn open book + bookmark ribbon + sparkle.
/// Pure CustomPainter — no assets, scales cleanly to any size.
class _DaybookMarkPainter extends CustomPainter {
  _DaybookMarkPainter({required this.sparkleProgress});
  final double sparkleProgress;

  static const _gold = Color(0xFFE8C87A);
  static const _goldBright = Color(0xFFF7E3B0);
  static const _goldDeep = Color(0xFFB8862F);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // ── Book geometry ──
    // Two pages in a slight V, meeting at a spine.
    // Everything scaled to fit within 100×90 area centered at (cx, cy).
    const w = 100.0;
    const h = 78.0;
    const spineGap = 2.0;

    final leftOuter = cx - w / 2;
    final rightOuter = cx + w / 2;
    final topEdge = cy - h / 2 + 8;
    final bottomEdge = cy + h / 2;
    final innerBottomY = bottomEdge - 10;

    // Left page — outer top corner → spine top → spine bottom → outer bottom
    final leftPage = Path()
      ..moveTo(leftOuter, topEdge + 4)
      ..lineTo(cx - spineGap, topEdge)
      ..lineTo(cx - spineGap, innerBottomY)
      ..lineTo(leftOuter, bottomEdge)
      ..close();

    // Right page — mirror
    final rightPage = Path()
      ..moveTo(cx + spineGap, topEdge)
      ..lineTo(rightOuter, topEdge + 4)
      ..lineTo(rightOuter, bottomEdge)
      ..lineTo(cx + spineGap, innerBottomY)
      ..close();

    // Fills — soft translucent gold on the pages
    final pageFill = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _gold.withValues(alpha: 0.18),
          _gold.withValues(alpha: 0.06),
        ],
      ).createShader(Rect.fromLTWH(0, topEdge, w, h));
    canvas.drawPath(leftPage, pageFill);
    canvas.drawPath(rightPage, pageFill);

    // Page outlines
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = _gold;
    canvas.drawPath(leftPage, outline);
    canvas.drawPath(rightPage, outline);

    // ── Page lines (text suggestion) ──
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = _gold.withValues(alpha: 0.42);

    // Left page: three short horizontal lines, foreshortened
    for (var i = 0; i < 3; i++) {
      final y = topEdge + 20 + i * 12;
      final x0 = leftOuter + 12;
      final x1 = cx - spineGap - 6 - i * 2;
      canvas.drawLine(Offset(x0, y), Offset(x1, y), line);
    }
    // Right page
    for (var i = 0; i < 3; i++) {
      final y = topEdge + 20 + i * 12;
      final x0 = cx + spineGap + 6 + i * 2;
      final x1 = rightOuter - 12;
      canvas.drawLine(Offset(x0, y), Offset(x1, y), line);
    }

    // ── Spine ──
    final spine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = _goldBright;
    canvas.drawLine(
      Offset(cx, topEdge),
      Offset(cx, innerBottomY),
      spine,
    );

    // ── Ribbon bookmark hanging from top of spine ──
    final ribbon = Path()
      ..moveTo(cx - 6, topEdge + 4)
      ..lineTo(cx + 6, topEdge + 4)
      ..lineTo(cx + 6, topEdge + 30)
      ..lineTo(cx, topEdge + 24)
      ..lineTo(cx - 6, topEdge + 30)
      ..close();
    final ribbonPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_goldBright, _goldDeep],
      ).createShader(Rect.fromLTWH(cx - 6, topEdge + 4, 12, 30));
    canvas.drawPath(ribbon, ribbonPaint);

    // ── Sparkle — 4-point star crossing the mark ──
    if (sparkleProgress > 0.01 && sparkleProgress < 1.0) {
      // Travels diagonally from top-right to bottom-left of the mark
      final t = sparkleProgress;
      final sparkleX = cx + 44 - t * 88;
      final sparkleY = topEdge - 6 + t * (h + 20);
      final sparkleOpacity =
          math.sin(t * math.pi).clamp(0.0, 1.0);
      if (sparkleOpacity > 0.01) {
        _drawSparkle(
          canvas,
          Offset(sparkleX, sparkleY),
          8.0,
          sparkleOpacity,
        );
      }
    }
  }

  void _drawSparkle(Canvas canvas, Offset center, double size, double opacity) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white.withValues(alpha: opacity);
    final glow = Paint()
      ..style = PaintingStyle.fill
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFF7E3B0).withValues(alpha: 0.6 * opacity),
          const Color(0xFFF7E3B0).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size * 3));

    canvas.drawCircle(center, size * 3, glow);

    final path = Path()
      ..moveTo(center.dx, center.dy - size)
      ..quadraticBezierTo(
        center.dx + size * 0.15,
        center.dy - size * 0.15,
        center.dx + size,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + size * 0.15,
        center.dy + size * 0.15,
        center.dx,
        center.dy + size,
      )
      ..quadraticBezierTo(
        center.dx - size * 0.15,
        center.dy + size * 0.15,
        center.dx - size,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - size * 0.15,
        center.dy - size * 0.15,
        center.dx,
        center.dy - size,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _DaybookMarkPainter old) =>
      old.sparkleProgress != sparkleProgress;
}
