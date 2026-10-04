import 'package:flutter/material.dart';

class DaybookDrawerLogo extends StatelessWidget {
  const DaybookDrawerLogo({
    super.key,
    this.compact = false,
    this.onTap,
  });

  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _DrawerMark(size: compact ? 26 : 30),
        const SizedBox(width: 10),
        Text(
          'Daybook',
          style: TextStyle(
            fontSize: compact ? 15 : 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.35,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );

    if (onTap == null) {
      return content;
    }

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
          child: content,
        ),
      ),
    );
  }
}

class _DrawerMark extends StatelessWidget {
  const _DrawerMark({
    required this.size,
  });

  final double size;

  static const pine = Color(0xFF2B6E63);
  static const amber = Color(0xFFF5A300);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DrawerMarkPainter(),
      ),
    );
  }
}

class _DrawerMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100.0;

    canvas.scale(s);

    // Compact rounded pine tile.
    final tile = RRect.fromRectAndRadius(
      const Rect.fromLTWH(2, 2, 96, 96),
      const Radius.circular(26),
    );

    canvas.drawRRect(
      tile,
      Paint()
        ..style = PaintingStyle.fill
        ..color = _DrawerMark.pine,
    );

    // White D.
    final d = Path()
      ..moveTo(28, 22)
      ..lineTo(48, 22)
      ..cubicTo(68, 22, 80, 34, 80, 50)
      ..cubicTo(80, 67, 68, 78, 48, 78)
      ..lineTo(28, 78)
      ..close();

    canvas.drawPath(
      d,
      Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white,
    );

    // Cut the inside of the D with pine.
    final inner = Path()
      ..moveTo(45, 35)
      ..lineTo(48, 35)
      ..cubicTo(58, 35, 64, 40, 64, 50)
      ..cubicTo(64, 60, 58, 65, 48, 65)
      ..lineTo(45, 65)
      ..close();

    canvas.drawPath(
      inner,
      Paint()
        ..style = PaintingStyle.fill
        ..color = _DrawerMark.pine,
    );

    // Small amber bookmark accent.
    final bookmark = Path()
      ..moveTo(51, 21)
      ..lineTo(62, 21)
      ..lineTo(62, 44)
      ..lineTo(56.5, 40)
      ..lineTo(51, 44)
      ..close();

    canvas.drawPath(
      bookmark,
      Paint()
        ..style = PaintingStyle.fill
        ..color = _DrawerMark.amber,
    );
  }

  @override
  bool shouldRepaint(covariant _DrawerMarkPainter oldDelegate) {
    return false;
  }
}
