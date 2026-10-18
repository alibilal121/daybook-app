import '../../core/i18n/l10n.dart';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Interactive, code-drawn Erydu book-and-leaf symbol.
///
/// All five shapes are drawn separately so they can animate independently.
/// The logo is transparent by default.
///
/// Public API is compatible with the previous EryduAnimatedLogo.
/// Call `play()` through a `GlobalKey<EryduAnimatedLogoState>` to replay it.
class EryduAnimatedLogo extends StatefulWidget {
  const EryduAnimatedLogo({
    super.key,
    this.size = 200,
    this.autoPlay = true,
    this.holdUntilReady = false,
    this.onComplete,
    this.primaryPine = const Color(0xFF2B6E63),
    this.darkPine = const Color(0xFF1F544B),
    this.paper = const Color(0xFFF1F4F0),
    this.lightBackground = const Color(0xFFDCEBE5),
    this.shadowColor = const Color(0x2210201C),
    this.showBackdrop = false,
    this.monochrome = false,
    this.replayOnTap = false,
  });

  final double size;
  final bool autoPlay;
  final bool holdUntilReady;
  final VoidCallback? onComplete;

  final Color primaryPine;
  final Color darkPine;
  final Color paper;
  final Color lightBackground;
  final Color shadowColor;
  final bool showBackdrop;
  final bool monochrome;
  final bool replayOnTap;

  @override
  State<EryduAnimatedLogo> createState() => EryduAnimatedLogoState();
}

class EryduAnimatedLogoState extends State<EryduAnimatedLogo>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _idle;

  bool _completed = false;
  bool _dependenciesReady = false;

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );

    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    _intro.addStatusListener(_onStatus);

    if (widget.autoPlay) {
      _intro.forward();
    } else {
      _completed = true;
      _intro.value = 1;
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;

    if (!_completed) {
      _completed = true;
      widget.onComplete?.call();
    }

    if (mounted && _dependenciesReady) {
      _syncIdle();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dependenciesReady = true;
    _syncIdle();
  }

  @override
  void didUpdateWidget(covariant EryduAnimatedLogo oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.autoPlay && !oldWidget.autoPlay) {
      play();
    }

    if (widget.holdUntilReady != oldWidget.holdUntilReady) {
      _syncIdle();
    }
  }

  void _syncIdle() {
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.holdUntilReady && _intro.isCompleted && !reducedMotion) {
      if (!_idle.isAnimating) _idle.repeat();
    } else {
      _idle.stop();
      if (_idle.value != 0) _idle.value = 0;
    }
  }

  /// Replay the opening animation.
  ///
  /// Useful for splash screens, interactive branding,
  /// or tapping the logo in the navigation drawer.
  void play() {
    if (!mounted) return;

    _completed = false;

    _idle
      ..stop()
      ..value = 0;

    _intro.forward(from: 0);
  }

  @override
  void dispose() {
    _intro.removeStatusListener(_onStatus);
    _intro.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final artwork = RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_intro, _idle]),
        builder: (context, child) {
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _EryduPainter(
              progress: reducedMotion ? 1 : _intro.value,
              idleProgress: reducedMotion ? 0 : _idle.value,
              holding: widget.holdUntilReady && !reducedMotion,
              primary: widget.primaryPine,
              dark: widget.darkPine,
              background: widget.lightBackground,
              shadow: widget.shadowColor,
              showBackdrop: widget.showBackdrop,
              monochrome: widget.monochrome,
            ),
          );
        },
      ),
    );

    return Semantics(
      label: context.t('ui.erydu_logo'),
      image: true,
      button: widget.replayOnTap,
      child: widget.replayOnTap
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: play,
              child: artwork,
            )
          : artwork,
    );
  }
}

/// The drawing uses a 1248 x 1248 coordinate space.
///
/// This is a vector tracing of the approved Erydu mark:
/// - Two large, open-book pages
/// - Two smaller upper pages/leaves
/// - One central growing leaf
///
/// Each shape has an independent entrance animation.
class _EryduPainter extends CustomPainter {
  const _EryduPainter({
    required this.progress,
    required this.idleProgress,
    required this.holding,
    required this.primary,
    required this.dark,
    required this.background,
    required this.shadow,
    required this.showBackdrop,
    required this.monochrome,
  });

  final double progress;
  final double idleProgress;
  final bool holding;

  final Color primary;
  final Color dark;
  final Color background;
  final Color shadow;
  final bool showBackdrop;
  final bool monochrome;

  static const double _viewSize = 1248;

  double _phase(double start, double end) {
    return ((progress - start) / (end - start)).clamp(0.0, 1.0);
  }

  double _ease(double start, double end) {
    return Curves.easeOutCubic.transform(_phase(start, end));
  }

  double _between(double a, double b, double t) {
    return lerpDouble(a, b, t)!;
  }

  Paint _fill(
    Color color, {
    required double alpha,
    Rect? bounds,
    Color? second,
  }) {
    final paint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: alpha.clamp(0, 1));

    if (!monochrome && bounds != null && second != null) {
      paint.shader = LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          color.withValues(alpha: alpha.clamp(0, 1)),
          second.withValues(alpha: alpha.clamp(0, 1)),
        ],
      ).createShader(bounds);
    }

    return paint;
  }

  /// Left page of the open book.
  Path _leftPage() {
    return Path()
      ..moveTo(266, 574)
      ..cubicTo(398, 585, 552, 652, 604, 749)
      ..cubicTo(616, 771, 620, 799, 620, 835)
      ..lineTo(620, 889)
      ..cubicTo(525, 798, 398, 761, 279, 759)
      ..quadraticBezierTo(266, 758, 266, 746)
      ..lineTo(266, 574)
      ..close();
  }

  /// Right page of the open book.
  Path _rightPage() {
    return Path()
      ..moveTo(982, 574)
      ..cubicTo(850, 585, 696, 652, 644, 749)
      ..cubicTo(632, 771, 628, 799, 628, 835)
      ..lineTo(628, 889)
      ..cubicTo(723, 798, 850, 761, 969, 759)
      ..quadraticBezierTo(982, 758, 982, 746)
      ..lineTo(982, 574)
      ..close();
  }

  /// Smaller upper-left page, growing toward the center.
  Path _leftLeaf() {
    return Path()
      ..moveTo(325, 466)
      ..cubicTo(440, 494, 520, 537, 566, 598)
      ..cubicTo(591, 630, 606, 676, 612, 737)
      ..cubicTo(575, 647, 476, 591, 361, 560)
      ..cubicTo(336, 553, 325, 539, 325, 514)
      ..lineTo(325, 466)
      ..close();
  }

  /// Smaller upper-right page, growing toward the center.
  Path _rightLeaf() {
    return Path()
      ..moveTo(923, 466)
      ..cubicTo(808, 494, 728, 537, 682, 598)
      ..cubicTo(657, 630, 642, 676, 636, 737)
      ..cubicTo(673, 647, 772, 591, 887, 560)
      ..cubicTo(912, 553, 923, 539, 923, 514)
      ..lineTo(923, 466)
      ..close();
  }

  /// Central leaf with the distinctive curved inner opening.
  Path _centerLeaf() {
    return Path()
      ..moveTo(724, 329)
      ..cubicTo(749, 385, 755, 441, 747, 483)
      ..cubicTo(740, 523, 722, 548, 695, 579)
      ..cubicTo(662, 615, 640, 635, 625, 659)
      ..cubicTo(624, 601, 634, 541, 685, 470)
      ..cubicTo(643, 490, 608, 540, 605, 628)
      ..cubicTo(567, 585, 558, 537, 575, 485)
      ..cubicTo(594, 427, 648, 390, 691, 355)
      ..quadraticBezierTo(712, 339, 724, 329)
      ..close();
  }

  void _drawAnimatedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required Offset anchor,
    required double reveal,
    double startScale = 1.0,
    double startRotation = 0,
    double offsetX = 0,
    double offsetY = 0,
  }) {
    if (reveal <= 0) return;

    final scale = _between(startScale, 1, reveal);
    final rotation = _between(startRotation, 0, reveal);

    canvas.save();

    canvas.translate(
      anchor.dx + offsetX * (1 - reveal),
      anchor.dy + offsetY * (1 - reveal),
    );

    canvas.rotate(rotation);
    canvas.scale(scale, scale);
    canvas.translate(-anchor.dx, -anchor.dy);

    canvas.drawPath(path, paint);

    canvas.restore();
  }

  void _drawSymbol(Canvas canvas) {
    final pages = _ease(0.00, 0.43);
    final sideLeaves = _ease(0.22, 0.80);
    final centerLeaf = _ease(0.43, 0.94);

    final pageLeft = _leftPage();
    final pageRight = _rightPage();
    final leafLeft = _leftLeaf();
    final leafRight = _rightLeaf();
    final leafCenter = _centerLeaf();

    final leftColor = monochrome ? primary : dark;
    final rightColor = primary;

    // Pages unfold outwards.
    _drawAnimatedPath(
      canvas,
      pageLeft,
      _fill(
        leftColor,
        alpha: pages,
        bounds: const Rect.fromLTWH(265, 570, 355, 320),
        second: primary,
      ),
      anchor: const Offset(620, 889),
      reveal: pages,
      startScale: 1.0,
      startRotation: 0.13,
      offsetX: 40,
      offsetY: 22,
    );

    _drawAnimatedPath(
      canvas,
      pageRight,
      _fill(
        rightColor,
        alpha: pages,
        bounds: const Rect.fromLTWH(628, 570, 355, 320),
        second: monochrome ? primary : const Color(0xFF348C78),
      ),
      anchor: const Offset(628, 889),
      reveal: pages,
      startScale: 1.0,
      startRotation: -0.13,
      offsetX: -40,
      offsetY: 22,
    );

    // Smaller upper leaves grow after the book begins opening.
    _drawAnimatedPath(
      canvas,
      leafLeft,
      _fill(
        leftColor,
        alpha: sideLeaves,
        bounds: const Rect.fromLTWH(325, 466, 290, 275),
        second: primary,
      ),
      anchor: const Offset(612, 737),
      reveal: sideLeaves,
      startScale: 1.0,
      startRotation: -0.19,
      offsetX: 16,
      offsetY: 38,
    );

    _drawAnimatedPath(
      canvas,
      leafRight,
      _fill(
        rightColor,
        alpha: sideLeaves,
        bounds: const Rect.fromLTWH(635, 466, 290, 275),
        second: monochrome ? primary : const Color(0xFF39917E),
      ),
      anchor: const Offset(636, 737),
      reveal: sideLeaves,
      startScale: 1.0,
      startRotation: 0.19,
      offsetX: -16,
      offsetY: 38,
    );

    // The original green top leaf rises, then gently sways from its base.
    // No zoom, added sheets, or changes to its vector outline.
    final leafReady = centerLeaf.clamp(0.0, 1.0);
    final sway = holding && progress >= 1.0
        ? math.sin(idleProgress * math.pi * 2) * 0.065
        : 0.0;
    final pulse = holding && progress >= 1.0
        ? (0.5 + 0.5 * math.sin(idleProgress * math.pi * 2 - 0.8))
        : 0.0;

    canvas.save();
    canvas.translate(625, 659);
    canvas.rotate(sway);
    canvas.translate(-625, -659);

    _drawAnimatedPath(
      canvas,
      leafCenter,
      _fill(
        primary,
        alpha: leafReady,
        bounds: const Rect.fromLTWH(560, 329, 205, 330),
        second: monochrome ? primary : const Color(0xFF67B49A),
      ),
      anchor: const Offset(625, 659),
      reveal: leafReady,
      startScale: 1.0,
      offsetY: 65,
    );

    // Green-gold light breathing inside the real leaf, never over its edge.
    if (pulse > 0 && !monochrome) {
      canvas.save();
      canvas.clipPath(leafCenter);
      canvas.drawRect(
        const Rect.fromLTWH(560, 329, 205, 330),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              const Color(0xFFFFE595).withValues(alpha: 0.43 * pulse),
              const Color(0xFFFFD36B).withValues(alpha: 0.22 * pulse),
              const Color(0xFFB7E6B8).withValues(alpha: 0.06 * pulse),
            ],
          ).createShader(const Rect.fromLTWH(560, 329, 205, 330)),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    canvas.save();

    final scale = math.min(
      size.width / _viewSize,
      size.height / _viewSize,
    );

    final offsetX = (size.width - _viewSize * scale) / 2;
    final offsetY = (size.height - _viewSize * scale) / 2;

    canvas.translate(offsetX, offsetY);
    canvas.scale(scale);

    if (showBackdrop) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(80, 80, 1088, 1088),
          const Radius.circular(200),
        ),
        Paint()..color = background,
      );
    }

    // Keep the book and approved silhouette perfectly stationary.
    _drawSymbol(canvas);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EryduPainter old) {
    return old.progress != progress ||
        old.idleProgress != idleProgress ||
        old.holding != holding ||
        old.primary != primary ||
        old.dark != dark ||
        old.background != background ||
        old.shadow != shadow ||
        old.showBackdrop != showBackdrop ||
        old.monochrome != monochrome;
  }
}
