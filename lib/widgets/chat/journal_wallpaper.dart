import 'package:flutter/material.dart';

/// Port of React's `.chat-wallpaper`.
/// Three stacked layers:
///   1. Pine radial glow anchored at the top
///   2. Vertical fade that dissolves the pattern toward the composer
///   3. Dot grid, 1px pine dots every 22px
class JournalWallpaper extends StatelessWidget {
  const JournalWallpaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _WallpaperPainter(dark: dark)),
        ),
        child,
      ],
    );
  }
}

class _WallpaperPainter extends CustomPainter {
  _WallpaperPainter({required this.dark});
  final bool dark;

  Color get _paper => dark ? const Color(0xFF0C1311) : const Color(0xFFF1F4F0);
  Color get _pine => dark ? const Color(0xFF52C2A8) : const Color(0xFF2B6E63);
  double get _glowA => dark ? 0.10 : 0.13;
  double get _dotA => dark ? 0.09 : 0.16;
  double get _fadeA => dark ? 0.85 : 0.90;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Base paper
    canvas.drawRect(rect, Paint()..color = _paper);

    // 2. Pine glow — radial ellipse anchored at the top
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          _pine.withValues(alpha: _glowA),
          _pine.withValues(alpha: 0),
        ],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * -0.12),
        width: size.width * 1.2,
        height: size.height * 0.55,
      ));
    canvas.drawRect(rect, glowPaint);

    // 3. Dot grid — 1px pine dots at 22px spacing, faded toward the bottom
    const spacing = 22.0;
    const dotRadius = 1.0;
    final dotPaint = Paint();
    for (double y = 11.0; y < size.height; y += spacing) {
      final t = (y / size.height).clamp(0.0, 1.0);
      final opacity = (_dotA * (1.0 - t * _fadeA)).clamp(0.0, 1.0);
      dotPaint.color = _pine.withValues(alpha: opacity);
      for (double x = 11.0; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), dotRadius, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_WallpaperPainter old) => old.dark != dark;
}
