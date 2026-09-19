import 'package:flutter/material.dart';
import '../../core/audio/sound_service.dart';
import '../../theme/app_theme.dart';

/// Duolingo-style winding path lesson node.
/// Renders ONE button. The parent UnitSection stacks many.
class LessonButton extends StatefulWidget {
  final int index;
  final int totalCount;
  final bool locked;
  final bool current;
  final bool completed;
  final double percentage;
  final VoidCallback? onTap;

  const LessonButton({
    super.key,
    required this.index,
    required this.totalCount,
    this.locked = false,
    this.current = false,
    this.completed = false,
    this.percentage = 0,
    this.onTap,
  });

  @override
  State<LessonButton> createState() => _LessonButtonState();
}

class _LessonButtonState extends State<LessonButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce;

  @override
  void initState() {
    super.initState();
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  /// Duolingo 8-cycle indent pattern:
  ///   0 → +40 → +80 → +40 → 0 → -40 → -80 → -40
  /// The key is we go through a smooth S shape.
  double _offsetX() {
    const cycle = [0, 40, 80, 40, 0, -40, -80, -40];
    final i = widget.index % cycle.length;
    return cycle[i].toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = widget.index == widget.totalCount - 1;

    Color bg;
    Color shadow;
    Color iconColor;
    IconData icon;

    if (widget.current) {
      bg = AppColors.green;
      shadow = AppColors.greenDark;
      iconColor = Colors.white;
      icon = Icons.star_rounded;
    } else if (widget.completed) {
      bg = AppColors.green;
      shadow = AppColors.greenDark;
      iconColor = Colors.white;
      icon = Icons.check_rounded;
    } else if (isLast) {
      bg = widget.locked ? AppColors.neutral200 : AppColors.green;
      shadow = widget.locked ? AppColors.neutral400 : AppColors.greenDark;
      iconColor = widget.locked ? AppColors.neutral400 : Colors.white;
      icon = Icons.workspace_premium_rounded;
    } else if (widget.locked) {
      bg = AppColors.neutral200;
      shadow = AppColors.neutral400;
      iconColor = AppColors.neutral400;
      icon = Icons.star_rounded;
    } else {
      bg = AppColors.green;
      shadow = AppColors.greenDark;
      iconColor = Colors.white;
      icon = Icons.star_rounded;
    }

    return SizedBox(
      height: widget.current ? 172 : 100,
      child: Center(
        child: Transform.translate(
          offset: Offset(_offsetX(), 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.current) ...[
                SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.15),
                    end: const Offset(0, -0.15),
                  ).animate(
                    CurvedAnimation(parent: _bounce, curve: Curves.easeInOut),
                  ),
                  child: const _StartBubble(),
                ),
                const SizedBox(height: 4),
              ],
              GestureDetector(
                onTap: widget.locked
                    ? null
                    : () {
                        sfx('tap');
                        widget.onTap?.call();
                      },
                child: widget.current
                    ? _CurrentNode(
                        bg: bg,
                        shadow: shadow,
                        icon: icon,
                        iconColor: iconColor,
                        percentage: widget.percentage,
                      )
                    : _SimpleNode(
                        bg: bg,
                        shadow: shadow,
                        icon: icon,
                        iconColor: iconColor,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── START bubble ────────────────────────────────────
class _StartBubble extends StatelessWidget {
  const _StartBubble();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.neutral200, width: 2),
          ),
          child: const Text(
            'START',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: AppColors.green,
            ),
          ),
        ),
        CustomPaint(
          size: const Size(16, 8),
          painter: _DownArrowPainter(),
        ),
      ],
    );
  }
}

class _DownArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = AppColors.neutral200
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Simple 70×70 with 3D shadow ─────────────────────
class _SimpleNode extends StatelessWidget {
  final Color bg;
  final Color shadow;
  final IconData icon;
  final Color iconColor;

  const _SimpleNode({
    required this.bg,
    required this.shadow,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      height: 78,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: 4,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(color: shadow, shape: BoxShape.circle),
            ),
          ),
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Center(child: Icon(icon, color: iconColor, size: 36)),
          ),
        ],
      ),
    );
  }
}

// ── Current node with progress ring ─────────────────
class _CurrentNode extends StatelessWidget {
  final Color bg;
  final Color shadow;
  final IconData icon;
  final Color iconColor;
  final double percentage;

  const _CurrentNode({
    required this.bg,
    required this.shadow,
    required this.icon,
    required this.iconColor,
    required this.percentage,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 110,
      height: 110,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 110,
            height: 110,
            child: CustomPaint(
              painter: _RingPainter(progress: percentage / 100),
            ),
          ),
          _SimpleNode(
            bg: bg,
            shadow: shadow,
            icon: icon,
            iconColor: iconColor,
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 7.0;
    final radius = (size.width - strokeWidth) / 2;

    final track = Paint()
      ..color = AppColors.neutral200
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final prog = Paint()
      ..color = AppColors.green
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, track);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -1.5708,
        6.2832 * progress.clamp(0.0, 1.0),
        false,
        prog,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}
