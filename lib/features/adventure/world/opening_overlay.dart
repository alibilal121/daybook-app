import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

import '../../../providers/locale_provider.dart';

import '../../../core/i18n/l10n.dart';
/// Port of React's `<Overlay>` + `<RuneOrnament>` shown while the world
/// is loading. Radial cream backdrop, spinning gold rune ring, English
/// (or current-locale) title, Arabic subtitle.
class OpeningOverlay extends StatelessWidget {
  const OpeningOverlay({super.key});

  static const _goldLit = Color(0xFFB8862F);
  static const _textDim = Color.fromRGBO(74, 58, 34, 0.72);

  @override
  Widget build(BuildContext context) {
    final isAr =
        context.watch<LocaleProvider>().locale.languageCode == 'ar';

    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          // React: `at 50% 42%` → Flutter Alignment x=0, y=-0.16
          center: Alignment(0, -0.16),
          radius: 1.4,
          colors: [
            Color.fromRGBO(255, 250, 238, 0.94),
            Color.fromRGBO(240, 222, 190, 0.97),
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _RuneOrnament(),
            const SizedBox(height: 24),
            Text(
              isAr ? 'جارٍ فتح الأطلس' : context.t('auto.opening_the_atlas'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'serif',
                fontSize: 44,
                fontWeight: FontWeight.w600,
                color: _goldLit,
                letterSpacing: 2.5,
                shadows: [
                  Shadow(
                    color: Color.fromRGBO(232, 200, 122, 0.32),
                    blurRadius: 70,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'جارٍ فتح الأطلس',
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 18,
                fontWeight: FontWeight.w400,
                color: _textDim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Spinning rune ornament
// ═════════════════════════════════════════════════════════════════

class _RuneOrnament extends StatefulWidget {
  const _RuneOrnament();
  @override
  State<_RuneOrnament> createState() => _RuneOrnamentState();
}

class _RuneOrnamentState extends State<_RuneOrnament>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _t = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) {
      setState(() => _t = e.inMicroseconds / 1e6);
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      height: 140,
      child: CustomPaint(painter: _RuneOrnamentPainter(t: _t)),
    );
  }
}

class _RuneOrnamentPainter extends CustomPainter {
  _RuneOrnamentPainter({required this.t});
  final double t;

  static const _gold = Color(0xFFB8862F);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Outer ring — r=56, gold 0.55, 1px
    canvas.drawCircle(
      Offset(cx, cy),
      56,
      Paint()
        ..color = const Color.fromRGBO(184, 134, 47, 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Inner ring — r=40, gold 0.26, 1px
    canvas.drawCircle(
      Offset(cx, cy),
      40,
      Paint()
        ..color = const Color.fromRGBO(184, 134, 47, 0.26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // 6 rotating X-shaped runes — orbit r=48, spin 0.8 rad/s
    for (var i = 0; i < 6; i++) {
      final a = t * 0.8 + i * (math.pi / 3);
      final x = cx + math.cos(a) * 48;
      final y = cy + math.sin(a) * 48;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(a + math.pi / 2);

      final stroke = Paint()
        ..color = _gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3;
      canvas.drawLine(const Offset(-4, -4), const Offset(4, 4), stroke);
      canvas.drawLine(const Offset(4, -4), const Offset(-4, 4), stroke);

      canvas.restore();
    }

    // Pulsing center glow — radial from center, radius 20-28, gold
    final pulse = 0.5 + 0.5 * math.sin(t * 2.2);
    final glowRadius = 20 + pulse * 8;
    final glow = ui.Gradient.radial(
      Offset(cx, cy),
      glowRadius,
      [
        Color.fromRGBO(212, 168, 67, 0.6 * pulse + 0.2),
        const Color.fromRGBO(212, 168, 67, 0),
      ],
      const [0.0, 1.0],
    );
    canvas.drawCircle(
      Offset(cx, cy),
      30,
      Paint()..shader = glow,
    );
  }

  @override
  bool shouldRepaint(covariant _RuneOrnamentPainter old) => old.t != t;
}
