import 'dart:math' as math;

import 'package:flutter/material.dart';

class DaybookAnimatedLogo extends StatefulWidget {
  const DaybookAnimatedLogo({
    super.key,
    this.size = 200,
    this.autoPlay = true,
    this.holdUntilReady = false,
    this.onComplete,
    this.background = const Color(0xFF2F5E54),
    this.letter = Colors.white,
    this.accent = const Color(0xFFEFAA3B),
    this.showSun = true,
  });

  final double size;
  final bool autoPlay;
  final bool holdUntilReady;
  final VoidCallback? onComplete;

  final Color background;
  final Color letter;
  final Color accent;
  final bool showSun;

  @override
  State<DaybookAnimatedLogo> createState() => DaybookAnimatedLogoState();
}

class DaybookAnimatedLogoState extends State<DaybookAnimatedLogo>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _holdController;

  bool _completed = false;
  bool _initDone = false;
  bool _holdPending = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _controller.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;

      if (!_completed) {
        _completed = true;
        widget.onComplete?.call();
      }

      // Setting `_controller.value = 1` below completes the animation
      // synchronously, i.e. still inside initState, where MediaQuery cannot be
      // read yet. Wait for didChangeDependencies in that case.
      if (!_initDone) {
        _holdPending = true;
        return;
      }
      _startHold();
    });

    if (widget.autoPlay) {
      _controller.forward(from: 0);
    } else {
      _controller.value = 1;
    }
    _initDone = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_holdPending) {
      _holdPending = false;
      _startHold();
    }
  }

  void _startHold() {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    if (widget.holdUntilReady && !reduceMotion) {
      if (!_holdController.isAnimating) {
        _holdController.repeat(reverse: true);
      }
    }
  }

  @override
  void didUpdateWidget(covariant DaybookAnimatedLogo oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.autoPlay && !oldWidget.autoPlay) {
      play();
    }

    if (widget.holdUntilReady != oldWidget.holdUntilReady) {
      if (widget.holdUntilReady) {
        if (_controller.isCompleted) {
          _startHold();
        }
      } else {
        _holdController.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  /// Replays only the amber-mark animation.
  void play() {
    _completed = false;

    _holdController
      ..stop()
      ..value = 0;

    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    _holdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Semantics(
      label: 'Daybook',
      image: true,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _controller,
            _holdController,
          ]),
          builder: (_, __) {
            return CustomPaint(
              size: Size.square(widget.size),
              painter: _DaybookLogoPainter(
                t: reduceMotion ? 1.0 : _controller.value,
                holdT: reduceMotion ? 0.0 : _holdController.value,
                holding: widget.holdUntilReady && !reduceMotion,
                background: widget.background,
                letter: widget.letter,
                accent: widget.accent,
                showSun: widget.showSun,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DaybookLogoPainter extends CustomPainter {
  const _DaybookLogoPainter({
    required this.t,
    required this.holdT,
    required this.holding,
    required this.background,
    required this.letter,
    required this.accent,
    required this.showSun,
  });

  final double t;
  final double holdT;
  final bool holding;

  final Color background;
  final Color letter;
  final Color accent;
  final bool showSun;

  static const double _w = 503;
  static const double _h = 496;

  double _progress(double start, double end) {
    return ((t - start) / (end - start)).clamp(0.0, 1.0);
  }

  double _ease(double start, double end) {
    return Curves.easeOutCubic.transform(
      _progress(start, end),
    );
  }

  double _back(double start, double end) {
    return Curves.easeOutBack.transform(
      _progress(start, end),
    );
  }

  double _damped(
    double start,
    double end, [
    double cycles = 2.0,
  ]) {
    final p = _progress(start, end);
    return math.sin(p * cycles * math.pi) * (1.0 - p);
  }

  Path _outer() {
    return Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(
            21,
            19,
            483,
            485,
          ),
          const Radius.circular(112),
        ),
      );
  }

  Path _dOuter() {
    return Path()
      ..moveTo(136, 103)
      ..lineTo(253, 103)
      ..cubicTo(304, 103, 344, 116, 373, 142)
      ..cubicTo(395, 162, 404, 201, 404, 248)
      ..cubicTo(404, 297, 395, 334, 374, 359)
      ..cubicTo(346, 390, 307, 397, 256, 397)
      ..lineTo(136, 397)
      ..cubicTo(122, 397, 114, 389, 114, 375)
      ..lineTo(114, 126)
      ..cubicTo(114, 112, 121, 103, 136, 103)
      ..close();
  }

  Path _dInner() {
    return Path()
      ..moveTo(172, 155)
      ..lineTo(250, 155)
      ..cubicTo(282, 155, 309, 166, 329, 190)
      ..cubicTo(341, 206, 347, 226, 347, 249)
      ..cubicTo(347, 274, 341, 298, 329, 314)
      ..cubicTo(311, 334, 286, 345, 258, 345)
      ..lineTo(172, 345)
      ..close();
  }

  Path _dBand() {
    return Path.combine(
      PathOperation.difference,
      _dOuter(),
      _dInner(),
    );
  }

  Path _bookmark() {
    return Path()
      ..moveTo(191, 103)
      ..lineTo(252, 103)
      ..lineTo(252, 230)
      ..lineTo(222, 207)
      ..lineTo(191, 230)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / _w;
    final sy = size.height / _h;

    canvas.save();
    canvas.scale(sx, sy);

    // ================================================================
    // STATIC BRAND MARK
    //
    // NOTHING HERE ANIMATES.
    // ================================================================

    canvas.drawPath(
      _outer(),
      Paint()
        ..style = PaintingStyle.fill
        ..color = background,
    );

    canvas.drawPath(
      _dBand(),
      Paint()
        ..style = PaintingStyle.fill
        ..color = letter,
    );

    // ================================================================
    // ONLY THE AMBER ELEMENT ANIMATES
    // ================================================================

    // ------------------------------------------------
    // 1. Sunrise
    // ------------------------------------------------

    if (showSun && t >= 0.32) {
      final sunProgress = Curves.easeOutBack.transform(
        _progress(0.32, 0.72),
      );

      final sunY = 402.0 - (57.0 * sunProgress);

      final sunScale = 0.35 + 0.65 * sunProgress;

      canvas.save();

      // Sunrise is hidden behind the lower portion of the D.
      canvas.clipPath(_dInner());

      canvas.translate(265, 345);
      canvas.scale(sunScale, sunScale);
      canvas.translate(-265, -345);

      canvas.drawCircle(
        Offset(265, sunY),
        55,
        Paint()
          ..style = PaintingStyle.fill
          ..color = accent,
      );

      canvas.restore();
    }

    // ------------------------------------------------
    // 2. Bookmark drop
    // ------------------------------------------------

    final drop = _back(0.05, 0.46);

    // ------------------------------------------------
    // 3. Natural swing
    // ------------------------------------------------

    final swingProgress = _progress(0.38, 0.94);

    final swing = math.sin(
          swingProgress * math.pi * 2.2,
        ) *
        math.sin(
          swingProgress * math.pi,
        ) *
        0.16;

    // ------------------------------------------------
    // 4. Final gentle settle
    // ------------------------------------------------

    final settle = _damped(
      0.56,
      1.0,
      2.2,
    );

    // ------------------------------------------------
    // 5. Optional hold breathing
    //
    // Only the amber mark breathes.
    // ------------------------------------------------

    final holdScale = holding
        ? 1.0 +
            math.sin(
                  holdT * math.pi * 2,
                ) *
                0.018
        : 1.0;

    canvas.save();

    // Start above the D and drop into position.
    canvas.translate(
      0,
      -48.0 + 48.0 * drop,
    );

    // Rotate around the bookmark attachment point.
    canvas.translate(221.5, 103);

    canvas.rotate(
      swing + settle * 0.025,
    );

    canvas.translate(-221.5, -103);

    // Slight elastic landing.
    canvas.translate(221.5, 160);

    canvas.scale(
      holdScale,
      holdScale,
    );

    canvas.translate(-221.5, -160);

    canvas.drawPath(
      _bookmark(),
      Paint()
        ..style = PaintingStyle.fill
        ..color = accent,
    );

    // ------------------------------------------------
    // 6. Diagonal light reflection
    // ------------------------------------------------

    final shimmerProgress = _ease(
      0.42,
      0.88,
    );

    if (shimmerProgress > 0 && shimmerProgress < 1) {
      final x = 145.0 + 135.0 * shimmerProgress;

      canvas.save();

      canvas.clipPath(_bookmark());

      final shimmer = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.38),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromLTWH(
            x - 24,
            75,
            50,
            180,
          ),
        );

      canvas.drawRect(
        Rect.fromLTWH(
          x - 25,
          70,
          50,
          190,
        ),
        shimmer,
      );

      canvas.restore();
    }

    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(
    covariant _DaybookLogoPainter oldDelegate,
  ) {
    return oldDelegate.t != t ||
        oldDelegate.holdT != holdT ||
        oldDelegate.holding != holding ||
        oldDelegate.background != background ||
        oldDelegate.letter != letter ||
        oldDelegate.accent != accent ||
        oldDelegate.showSun != showSun;
  }
}
