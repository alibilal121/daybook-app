import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A code-drawn owl inspired by the supplied black owl reference.
/// No image assets, SVGs, fonts, or third-party packages are required.
///
/// isCorrect: null = reference expression; true = happy; false = concerned.
/// Increment replayToken to replay a reaction when the result stays the same.
class EryduFeedbackOwl extends StatefulWidget {
  const EryduFeedbackOwl({
    super.key,
    this.isCorrect,
    this.size = 240,
    this.animate = true,
    this.replayToken = 0,
    this.showBadge = true,
    this.showLabel = false,
    this.showReferenceBackground = false,
    this.texture = true,
    this.correctLabel = 'Correct!',
    this.incorrectLabel = 'Not correct',
    this.neutralLabel = 'Erydu owl',
    this.correctColor = const Color(0xFF2B6E63),
    this.incorrectColor = const Color(0xFFB7444F),
  }) : assert(size > 0 && size < double.infinity);

  final bool? isCorrect;

  /// Maximum artwork width and height, before the optional text label.
  final double size;
  final bool animate;
  final int replayToken;
  final bool showBadge;
  final bool showLabel;

  /// Recreates the reference's dark square background and grey halo.
  /// Leave false for a transparent background in your app.
  final bool showReferenceBackground;
  final bool texture;
  final String correctLabel;
  final String incorrectLabel;
  final String neutralLabel;
  final Color correctColor;
  final Color incorrectColor;

  @override
  State<EryduFeedbackOwl> createState() => _EryduFeedbackOwlState();
}

class _EryduFeedbackOwlState extends State<EryduFeedbackOwl>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reaction;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _reaction = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      value: 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final firstBuild = !_dependenciesInitialized;
    _dependenciesInitialized = true;
    _reduceMotion = disabled;
    if (disabled || !widget.animate) {
      _reaction.stop();
      _reaction.value = 1;
    } else if (firstBuild && widget.isCorrect != null) {
      _reaction.forward(from: 0);
    }
  }

  bool _dependenciesInitialized = false;

  @override
  void didUpdateWidget(covariant EryduFeedbackOwl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animate || _reduceMotion || widget.isCorrect == null) {
      _reaction.stop();
      _reaction.value = 1;
    } else if (oldWidget.isCorrect != widget.isCorrect ||
        oldWidget.replayToken != widget.replayToken) {
      _reaction.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _reaction.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = switch (widget.isCorrect) {
      true => widget.correctLabel,
      false => widget.incorrectLabel,
      null => widget.neutralLabel,
    };
    final accent =
        widget.isCorrect == false ? widget.incorrectColor : widget.correctColor;
    return Semantics(
      label: label,
      image: true,
      liveRegion: widget.isCorrect != null,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              child: SizedBox.square(
                dimension: widget.size,
                child: CustomPaint(
                  painter: _OwlPainter(
                    reaction: _reaction,
                    result: widget.isCorrect,
                    badge: widget.showBadge,
                    background: widget.showReferenceBackground,
                    texture: widget.texture,
                    accent: accent,
                  ),
                  isComplex: true,
                ),
              ),
            ),
            if (widget.showLabel && widget.isCorrect != null) ...[
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: accent, fontWeight: FontWeight.w800),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OwlPainter extends CustomPainter {
  _OwlPainter({
    required this.reaction,
    required this.result,
    required this.badge,
    required this.background,
    required this.texture,
    required this.accent,
  }) : super(repaint: reaction);

  final Animation<double> reaction;
  final bool? result;
  final bool badge;
  final bool background;
  final bool texture;
  final Color accent;

  static const _black = Color(0xFF080909);
  static const _edge = Color(0xFF9C9C99);

  // Paths use the supplied image's 1024 x 1024 coordinate system.
  static final Path _head = Path()
    ..moveTo(296, 591)
    ..cubicTo(235, 554, 206, 470, 234, 380)
    ..cubicTo(246, 342, 254, 332, 248, 292)
    ..cubicTo(240, 248, 235, 198, 262, 173)
    ..cubicTo(287, 149, 334, 189, 366, 207)
    ..cubicTo(383, 218, 392, 209, 420, 202)
    ..cubicTo(493, 180, 560, 184, 622, 206)
    ..cubicTo(643, 214, 646, 219, 667, 208)
    ..cubicTo(711, 185, 741, 157, 760, 174)
    ..cubicTo(787, 197, 781, 256, 774, 295)
    ..cubicTo(767, 330, 782, 352, 793, 401)
    ..cubicTo(816, 489, 782, 565, 722, 596)
    ..cubicTo(639, 640, 378, 640, 296, 591)
    ..close();

  static final Path _body = Path()
    ..moveTo(343, 587)
    ..cubicTo(382, 573, 636, 574, 681, 594)
    ..cubicTo(711, 642, 721, 735, 714, 796)
    ..cubicTo(710, 846, 681, 878, 650, 891)
    ..cubicTo(584, 912, 423, 913, 364, 891)
    ..cubicTo(322, 869, 304, 831, 305, 785)
    ..cubicTo(302, 724, 309, 641, 343, 587)
    ..close();

  static final Path _wing = Path()
    ..moveTo(307, 583)
    ..cubicTo(268, 616, 240, 665, 243, 724)
    ..cubicTo(245, 785, 275, 829, 326, 846)
    ..cubicTo(302, 790, 311, 704, 334, 646)
    ..cubicTo(343, 619, 343, 593, 307, 583)
    ..close();

  static final Path _foot = Path()
    ..moveTo(356, 868)
    ..cubicTo(368, 839, 416, 841, 443, 856)
    ..cubicTo(461, 864, 473, 884, 471, 900)
    ..cubicTo(448, 916, 380, 913, 362, 905)
    ..cubicTo(349, 898, 349, 880, 356, 868)
    ..close();

  static final Path _beakTop = Path()
    ..moveTo(461, 464)
    ..cubicTo(477, 448, 490, 426, 512, 426)
    ..cubicTo(534, 427, 548, 450, 561, 467)
    ..cubicTo(565, 474, 563, 479, 555, 482)
    ..cubicTo(540, 487, 528, 505, 512, 505)
    ..cubicTo(493, 505, 479, 487, 466, 482)
    ..cubicTo(457, 479, 455, 475, 461, 464)
    ..close();

  static final List<Offset> _grain = () {
    final random = math.Random(4317);
    return List<Offset>.generate(
      3000,
      (_) => Offset(
        220 + random.nextDouble() * 580,
        165 + random.nextDouble() * 750,
      ),
      growable: false,
    );
  }();

  Paint _paint(Color color) => Paint()
    ..isAntiAlias = true
    ..color = color;

  void _outline(Canvas canvas, Path path, {double opacity = .42}) {
    canvas.drawPath(
      path,
      _paint(_edge.withValues(alpha: opacity))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );
  }

  void _glow(Canvas canvas, Rect bounds, Color color, {double opacity = 1}) {
    canvas.save();
    canvas.translate(bounds.center.dx, bounds.center.dy);
    canvas.scale(bounds.width / 2, bounds.height / 2);
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: 0),
          ],
        ).createShader(const Rect.fromLTWH(-1, -1, 2, 2)),
    );
    canvas.restore();
  }

  void _surface(
    Canvas canvas,
    Path path,
    Rect bounds, {
    required Alignment light,
    required List<Color> colors,
  }) {
    canvas.drawPath(
      path,
      Paint()
        ..isAntiAlias = true
        ..shader = RadialGradient(
          center: light,
          radius: .9,
          colors: colors,
          stops: const [0, .45, 1],
        ).createShader(bounds),
    );
  }

  void _texture(Canvas canvas, Path clip) {
    if (!texture) {
      return;
    }
    canvas.save();
    canvas.clipPath(clip);
    canvas.drawPoints(
      ui.PointMode.points,
      _grain,
      _paint(Colors.white.withValues(alpha: .035))..strokeWidth = .65,
    );
    canvas.translate(.75, .85);
    canvas.drawPoints(
      ui.PointMode.points,
      _grain,
      _paint(Colors.black.withValues(alpha: .07))..strokeWidth = .65,
    );
    canvas.restore();
  }

  void _drawWing(Canvas canvas, {required bool right, required double lift}) {
    canvas.save();
    if (right) {
      canvas.translate(1024, 0);
      canvas.scale(-1, 1);
    }
    canvas.translate(321, 605);
    canvas.rotate(lift);
    canvas.translate(-321, -605);
    _surface(
      canvas,
      _wing,
      const Rect.fromLTWH(239, 581, 110, 270),
      light: const Alignment(-.55, -.32),
      colors: const [Color(0xFF555657), Color(0xFF272829), _black],
    );
    canvas.save();
    canvas.clipPath(_wing);
    _glow(
      canvas,
      const Rect.fromLTWH(241, 615, 45, 197),
      const Color(0xFFAAAAAA),
      opacity: .16,
    );
    canvas.restore();
    _texture(canvas, _wing);
    _outline(canvas, _wing, opacity: .5);
    canvas.restore();
  }

  void _drawBody(Canvas canvas) {
    _surface(
      canvas,
      _body,
      const Rect.fromLTWH(302, 577, 416, 335),
      light: const Alignment(.35, -.43),
      colors: const [Color(0xFF525354), Color(0xFF262728), _black],
    );
    canvas.save();
    canvas.clipPath(_body);
    _glow(
      canvas,
      const Rect.fromLTWH(451, 604, 246, 160),
      const Color(0xFFA3A3A3),
      opacity: .15,
    );
    _glow(
      canvas,
      const Rect.fromLTWH(314, 591, 388, 125),
      Colors.black,
      opacity: .8,
    );
    _glow(
      canvas,
      const Rect.fromLTWH(277, 627, 99, 257),
      Colors.black,
      opacity: .6,
    );
    canvas.restore();
    _texture(canvas, _body);
    _outline(canvas, _body, opacity: .23);
  }

  void _drawFoot(Canvas canvas, bool right) {
    canvas.save();
    if (right) {
      canvas.translate(1020, 0);
      canvas.scale(-1, 1);
    }
    _surface(
      canvas,
      _foot,
      const Rect.fromLTWH(349, 844, 126, 69),
      light: const Alignment(.12, -.35),
      colors: const [Color(0xFF535456), Color(0xFF242526), _black],
    );
    _texture(canvas, _foot);
    _outline(canvas, _foot, opacity: .28);
    canvas.restore();
  }

  void _drawHead(Canvas canvas, double shake, double nod, double blink) {
    canvas.save();
    canvas.translate(512 + shake, 610);
    canvas.rotate(nod);
    canvas.translate(-512, -610);
    _surface(
      canvas,
      _head,
      const Rect.fromLTWH(223, 167, 575, 464),
      light: const Alignment(.24, -.6),
      colors: const [Color(0xFF676869), Color(0xFF353637), Color(0xFF090A0A)],
    );
    canvas.save();
    canvas.clipPath(_head);
    _glow(
      canvas,
      const Rect.fromLTWH(310, 172, 392, 74),
      const Color(0xFFBEBEBB),
      opacity: .36,
    );
    _glow(
      canvas,
      const Rect.fromLTWH(277, 244, 395, 307),
      Colors.black,
      opacity: .62,
    );
    _glow(
      canvas,
      const Rect.fromLTWH(501, 225, 230, 156),
      const Color(0xFFB6B6B5),
      opacity: .2,
    );
    _glow(
      canvas,
      const Rect.fromLTWH(245, 183, 79, 146),
      Colors.black,
      opacity: .78,
    );
    _glow(
      canvas,
      const Rect.fromLTWH(246, 167, 127, 91),
      const Color(0xFFBEBEBE),
      opacity: .28,
    );
    _glow(
      canvas,
      const Rect.fromLTWH(702, 171, 67, 125),
      const Color(0xFFE0E0DB),
      opacity: .25,
    );
    _glow(
      canvas,
      const Rect.fromLTWH(309, 505, 394, 154),
      Colors.black,
      opacity: .6,
    );
    canvas.restore();
    _texture(canvas, _head);
    _outline(canvas, _head, opacity: .7);
    _drawEye(canvas, right: false, blink: blink);
    _drawEye(canvas, right: true, blink: blink);
    if (result == false) {
      _drawConcern(canvas);
    }
    _drawBeak(canvas);
    canvas.restore();
  }

  void _drawEye(Canvas canvas, {required bool right, required double blink}) {
    canvas.save();
    if (right) {
      canvas.translate(1024, 0);
      canvas.scale(-1, 1);
    }
    final eye = Path()
      ..moveTo(373, 294)
      ..cubicTo(424, 291, 467, 328, 474, 382)
      ..cubicTo(482, 430, 458, 491, 412, 513)
      ..cubicTo(366, 534, 315, 516, 286, 477)
      ..cubicTo(260, 443, 262, 393, 280, 353)
      ..cubicTo(299, 316, 335, 294, 373, 294)
      ..close();
    canvas.drawShadow(eye, Colors.black, 7, false);
    _surface(
      canvas,
      eye,
      const Rect.fromLTWH(267, 294, 211, 232),
      light: const Alignment(.5, -.7),
      colors: const [Colors.white, Color(0xFFF6F6F5), Color(0xFFA7A8A5)],
    );
    canvas.drawPath(
      eye,
      _paint(const Color(0xFF040505))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.3,
    );
    final lookY = result == false ? 12.0 : (result == true ? -3.0 : 0.0);
    canvas.save();
    canvas.translate(0, lookY);
    final iris = Rect.fromCenter(
      center: const Offset(400, 410),
      width: 111,
      height: 116,
    );
    canvas.drawOval(iris.inflate(2), _paint(const Color(0xFF71716B)));
    canvas.drawOval(
      iris,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(.25, -.45),
          radius: .95,
          colors: [Color(0xFF333633), Color(0xFF111311), Color(0xFF454641)],
          stops: [0, .6, 1],
        ).createShader(iris),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(406, 408), width: 86, height: 85),
      _paint(const Color(0xFF010202)),
    );
    // Highlights are mirrored back so both eyes catch the same light.
    final shineX = right ? 385.0 : 422.0;
    _glow(
      canvas,
      Rect.fromCircle(center: Offset(shineX, 381), radius: 20),
      Colors.white,
      opacity: .26,
    );
    canvas.drawCircle(Offset(shineX, 381), 13.5, _paint(Colors.white));
    canvas.drawCircle(
      Offset(shineX, 381),
      13.5,
      _paint(const Color(0xFF171916))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.restore();
    if (blink > 0) {
      // Upper eyelids briefly close during a happy reaction.
      canvas.save();
      canvas.clipPath(eye);
      final bottom = 291 + 225 * blink;
      final lid = Path()
        ..moveTo(253, 284)
        ..lineTo(486, 284)
        ..lineTo(486, bottom)
        ..quadraticBezierTo(368, bottom + 26, 253, bottom)
        ..close();
      _surface(
        canvas,
        lid,
        const Rect.fromLTWH(253, 280, 236, 242),
        light: const Alignment(.4, -.8),
        colors: const [Color(0xFF585959), Color(0xFF303132), _black],
      );
      canvas.drawPath(
        lid,
        _paint(_black)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  void _drawConcern(Canvas canvas) {
    final brow = Path()
      ..moveTo(293, 328)
      ..cubicTo(330, 307, 390, 282, 448, 281);
    final paint = _paint(const Color(0xFF292A2B))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 19
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(brow, paint);
    canvas.save();
    canvas.translate(1024, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(brow, paint);
    canvas.restore();
  }

  void _drawBeak(Canvas canvas) {
    final sad = result == false;
    final mouth = Path()..moveTo(460, 477);
    if (sad) {
      mouth
        ..cubicTo(479, 491, 485, 504, 512, 504)
        ..cubicTo(539, 504, 546, 490, 563, 477)
        ..cubicTo(552, 511, 537, 525, 512, 526)
        ..cubicTo(489, 526, 472, 506, 460, 477);
    } else {
      mouth
        ..cubicTo(478, 489, 491, 503, 512, 503)
        ..cubicTo(533, 503, 548, 488, 563, 477)
        ..cubicTo(551, 521, 537, 547, 512, 547)
        ..cubicTo(485, 547, 470, 518, 460, 477);
    }
    mouth.close();
    _surface(
      canvas,
      mouth,
      const Rect.fromLTWH(459, 477, 105, 70),
      light: const Alignment(.25, -.5),
      colors: const [Colors.white, Color(0xFFC6C7C3), Color(0xFF757770)],
    );
    _outline(canvas, mouth, opacity: .8);
    final opening = Path()..moveTo(474, 487);
    if (sad) {
      // Closed, gently downturned seam.
      opening
        ..moveTo(486, 513)
        ..quadraticBezierTo(512, 499, 538, 513);
      canvas.drawPath(
        opening,
        _paint(const Color(0xFF343734))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    } else {
      opening
        ..quadraticBezierTo(512, 521, 550, 487)
        ..cubicTo(540, 511, 530, 530, 512, 531)
        ..cubicTo(495, 531, 482, 513, 474, 487)
        ..close();
      canvas.drawPath(opening, _paint(const Color(0xFF080A09)));
      canvas.drawPath(
        opening,
        _paint(const Color(0xFFF5F6F2))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
    canvas.drawShadow(_beakTop, Colors.black, 3, false);
    _surface(
      canvas,
      _beakTop,
      const Rect.fromLTWH(457, 426, 108, 80),
      light: const Alignment(.1, -.65),
      colors: const [Colors.white, Color(0xFFECEDEA), Color(0xFF91938D)],
    );
    canvas.drawPath(
      _beakTop,
      _paint(const Color(0xFFE1E3DC))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  void _drawBadge(Canvas canvas, double pop) {
    canvas.save();
    canvas.translate(738, 789);
    canvas.scale(pop);
    final circle = Path()..addOval(const Rect.fromLTWH(-54, -54, 108, 108));
    canvas.drawShadow(circle, Colors.black.withValues(alpha: .4), 5, false);
    canvas.drawCircle(Offset.zero, 54, _paint(accent));
    canvas.drawCircle(
      Offset.zero,
      50,
      _paint(Colors.white.withValues(alpha: .18))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final mark = Path();
    if (result == true) {
      mark
        ..moveTo(-23, 0)
        ..lineTo(-6, 17)
        ..lineTo(26, -19);
    } else {
      mark
        ..moveTo(-18, -18)
        ..lineTo(18, 18)
        ..moveTo(18, -18)
        ..lineTo(-18, 18);
    }
    canvas.drawPath(
      mark,
      _paint(Colors.white)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    canvas.save();
    final frame = background
        ? const Rect.fromLTWH(0, 0, 1024, 1024)
        : const Rect.fromLTWH(185, 137, 654, 800);
    final scale = math.min(
      size.width / frame.width,
      size.height / frame.height,
    );
    canvas.translate(
      (size.width - frame.width * scale) / 2,
      (size.height - frame.height * scale) / 2,
    );
    canvas.scale(scale);
    canvas.translate(-frame.left, -frame.top);
    if (background) {
      const rect = Rect.fromLTWH(0, 0, 1024, 1024);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, -.02),
            radius: .68,
            colors: [
              Color(0xFF999A97),
              Color(0xFF626360),
              Color(0xFF080909),
              Colors.black,
            ],
            stops: [0, .35, .76, 1],
          ).createShader(rect),
      );
    }
    _glow(
      canvas,
      const Rect.fromLTWH(280, 874, 466, 61),
      Colors.black,
      opacity: .5,
    );
    final t = reaction.value;
    final envelope = math.pow(1 - t, 2).toDouble();
    final happy = result == true;
    final bounce =
        happy ? -27 * math.sin(t * math.pi * 3).abs() * envelope : 0.0;
    final shake =
        result == false ? math.sin(t * math.pi * 6) * 17 * envelope : 0.0;
    final nod = happy ? math.sin(t * math.pi * 3) * .07 * envelope : 0.0;
    final wingLift = happy ? .16 * math.sin(t * math.pi * 3) * envelope : 0.0;
    final blink = happy && t > .12 && t < .38
        ? math.sin((t - .12) / .26 * math.pi) * .95
        : 0.0;
    canvas.save();
    canvas.translate(0, bounce);
    _drawWing(canvas, right: false, lift: wingLift);
    _drawWing(canvas, right: true, lift: wingLift);
    _drawBody(canvas);
    _drawFoot(canvas, false);
    _drawFoot(canvas, true);
    _drawHead(canvas, shake, nod, blink);
    canvas.restore();
    if (badge && result != null) {
      _drawBadge(canvas, .82 + .18 * Curves.easeOut.transform(t));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OwlPainter oldDelegate) =>
      oldDelegate.result != result ||
      oldDelegate.badge != badge ||
      oldDelegate.background != background ||
      oldDelegate.texture != texture ||
      oldDelegate.accent != accent ||
      oldDelegate.reaction != reaction;
}
