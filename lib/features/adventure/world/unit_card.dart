import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Ported from `engine/unitCard.js`. Draws a chapter/unit as an
/// illuminated card with number badge, title, progress bar, and status
/// icons (lock / checkmark).
void drawUnitCard(
  Canvas ctx,
  double cx,
  double cy, {
  required String title,
  required int rankOrder,
  required int lessonCount,
  required int doneCount,
  double t = 0,
  double hot = 0,
  bool locked = false,
  bool current = false,
  bool isArabic = false,
}) {
  const W = 130.0;
  const H = 170.0;
  const x = -W / 2;
  const y = -H / 2;

  final isDone = lessonCount > 0 && doneCount >= lessonCount;

  ctx.save();
  ctx.translate(cx, cy);

  // Halo behind
  if (current || hot > 0.2) {
    final haloR = 110 + hot * 40;
    final intensity = current ? 0.30 : 0.18 * hot;
    final haloRect = Rect.fromCircle(center: Offset.zero, radius: haloR);
    final halo = RadialGradient(
      colors: [
        const Color(0xFFFFF0B4).withValues(alpha: intensity),
        const Color(0xFFFFE2A0).withValues(alpha: intensity * 0.45),
        const Color(0xFFFFE2A0).withValues(alpha: 0),
      ],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(haloRect);
    ctx.drawCircle(Offset.zero, haloR, Paint()..shader = halo);
  }

  // Card body background
  late final List<Color> bgColors;
  if (locked) {
    bgColors = [
      const Color(0x6BD2C8B4),
      const Color(0x85B9AF9B),
    ];
  } else if (isDone) {
    bgColors = [
      const Color(0xF5FFFAE1),
      const Color(0xF5F0E4BE),
    ];
  } else if (current) {
    bgColors = [
      const Color(0xFCFFFDF0),
      const Color(0xFCF8E8BE),
    ];
  } else {
    bgColors = [
      const Color(0xE6FFFAEB),
      const Color(0xE6F3E6C8),
    ];
  }
  final bgGrad = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: bgColors,
  ).createShader(Rect.fromLTWH(x, y, W, H));

  final cardRect = RRect.fromRectAndRadius(
    Rect.fromLTWH(x, y, W, H),
    const Radius.circular(14),
  );
  ctx.drawRRect(cardRect, Paint()..shader = bgGrad);

  // Border
  late final Color borderCol;
  late final double borderW;
  if (current) {
    borderCol = const Color(0xFFE8C87A).withValues(alpha: 0.70 + hot * 0.30);
    borderW = 2.4;
  } else if (isDone) {
    borderCol = const Color(0x9E5A965A);
    borderW = 1.8;
  } else if (locked) {
    borderCol = const Color(0x6B827356);
    borderW = 1.4;
  } else {
    borderCol = const Color(0xFFB8862F).withValues(alpha: 0.48 + hot * 0.35);
    borderW = 1.7;
  }
  ctx.drawRRect(
    cardRect,
    Paint()
      ..color = borderCol
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderW,
  );

  // Glow ring for current
  if (current) {
    final glowRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x - 3, y - 3, W + 6, H + 6),
      const Radius.circular(17),
    );
    ctx.drawRRect(
      glowRRect,
      Paint()
        ..color = const Color(0xFFE8C87A).withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }

  // Number badge
  const bx = x + 22;
  const by = y + 22;
  const R = 15.0;

  Paint badgeFill;
  if (locked) {
    badgeFill = Paint()..color = const Color(0x8C968A76);
  } else if (isDone) {
    final grad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: const [Color(0xFF7CC07C), Color(0xFF4A8850)],
    ).createShader(Rect.fromCircle(center: const Offset(bx, by), radius: R));
    badgeFill = Paint()..shader = grad;
  } else {
    final grad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: const [Color(0xFFF0D888), Color(0xFFB8862F)],
    ).createShader(Rect.fromCircle(center: const Offset(bx, by), radius: R));
    badgeFill = Paint()..shader = grad;
  }
  ctx.drawCircle(const Offset(bx, by), R, badgeFill);
  ctx.drawCircle(
    const Offset(bx, by),
    R,
    Paint()
      ..color = const Color(0xE6FFFAF0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4,
  );

  // Badge number
  final numTP = TextPainter(
    text: TextSpan(
      text: '$rankOrder',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w900,
      ),
    ),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  )..layout();
  numTP.paint(ctx, Offset(bx - numTP.width / 2, by - numTP.height / 2 + 1));

  // Title (wrapped, max 3 lines)
  if (title.isNotEmpty) {
    final titleColor = locked
        ? const Color(0x7A4A3A22)
        : const Color(0xFF241A0E);
    final titleStyle = TextStyle(
      color: titleColor,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      height: 1.15,
      fontFamily: isArabic ? null : 'serif',
    );

    // Manual word wrap
    final words = title.split(RegExp(r'\s+'));
    final lines = <String>[];
    var cur = '';
    const maxW = W - 24;
    for (final w in words) {
      final test = cur.isEmpty ? w : '$cur $w';
      final tp = TextPainter(
        text: TextSpan(text: test, style: titleStyle),
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      if (tp.width > maxW && cur.isNotEmpty) {
        lines.add(cur);
        cur = w;
      } else {
        cur = test;
      }
    }
    if (cur.isNotEmpty) lines.add(cur);

    final trimmed = lines.take(3).toList();
    const lineH = 17.0;
    final titleCY = y + H * 0.42;
    final startY = titleCY - ((trimmed.length - 1) * lineH) / 2;

    for (var i = 0; i < trimmed.length; i++) {
      final tp = TextPainter(
        text: TextSpan(text: trimmed[i], style: titleStyle),
        textAlign: TextAlign.center,
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      )..layout(maxWidth: maxW);
      tp.paint(ctx, Offset(-tp.width / 2, startY + i * lineH - tp.height / 2));
    }
  }

  // Progress bar
  const barW = W - 28;
  const barH = 6.0;
  const barX = x + 14;
  const barY = y + H - 34;
  final pct = lessonCount > 0 ? math.min(1.0, doneCount / lessonCount) : 0.0;

  // Track
  ctx.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(barX, barY, barW, barH),
      const Radius.circular(barH / 2),
    ),
    Paint()..color = const Color(0x33785A32),
  );

  // Fill
  if (pct > 0.001) {
    final fillGrad = LinearGradient(
      colors: isDone
          ? const [Color(0xFF7CC07C), Color(0xFF4A8850)]
          : const [Color(0xFFF0D888), Color(0xFFB8862F)],
    ).createShader(Rect.fromLTWH(barX, 0, barX + barW, 0));
    ctx.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barX, barY, barW * pct, barH),
        const Radius.circular(barH / 2),
      ),
      Paint()..shader = fillGrad,
    );
  }

  // Lesson count label
  final countTP = TextPainter(
    text: TextSpan(
      text: '$doneCount/$lessonCount',
      style: TextStyle(
        color: locked ? const Color(0x734A3A22) : const Color(0xC74A3A22),
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  countTP.paint(
    ctx,
    Offset(-countTP.width / 2, barY + barH + 12 - countTP.height / 2),
  );

  // Lock icon (top right corner)
  if (locked) {
    final lockPaint = Paint()
      ..color = const Color(0xB8E8C87A)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final arc = Path()
      ..addArc(
        Rect.fromCircle(center: Offset(x + W - 24, y + 20), radius: 5),
        math.pi, math.pi,
      );
    ctx.drawPath(arc, lockPaint);
    ctx.drawRect(
      Rect.fromLTWH(x + W - 31, y + 20, 14, 11),
      Paint()..color = const Color(0xB8E8C87A),
    );
  }

  // Done checkmark
  if (isDone && !locked) {
    final checkPaint = Paint()
      ..color = const Color(0xFF4A8850)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final ckx = x + W - 24;
    final cky = y + 22;
    final check = Path()
      ..moveTo(ckx - 6, cky)
      ..lineTo(ckx - 2, cky + 5)
      ..lineTo(ckx + 7, cky - 5);
    ctx.drawPath(check, checkPaint);
  }

  ctx.restore();
}
