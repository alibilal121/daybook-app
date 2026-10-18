import 'dart:math';
import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';

import '../../../../../core/i18n/l10n.dart';
class SpinWheelGame extends StatefulWidget {
  const SpinWheelGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<SpinWheelGame> createState() => _SpinWheelGameState();
}

class _SpinWheelGameState extends State<SpinWheelGame>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  List<String> _segments = [];
  String? _result;
  bool _spinning = false;

  @override
  void initState() {
    super.initState();
    _segments = ((widget.payload['segments'] as List?) ?? [])
        .map((e) => e.toString())
        .toList();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic)
        .drive(Tween<double>(begin: 0, end: 0));
    _ctrl.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _finishSpin();
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _spin() {
    if (_spinning || widget.locked || _segments.isEmpty) return;
    final turns = 4 + Random().nextInt(3);
    final degrees = turns * 360 + Random().nextInt(360);
    _anim = Tween<double>(begin: 0, end: degrees * pi / 180).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
    );
    setState(() {
      _spinning = true;
      _result = null;
    });
    _ctrl.forward(from: 0);
  }

  void _finishSpin() {
    final degrees = (_anim.value * 180 / pi) % 360;
    final idx = ((360 - degrees) / (360 / _segments.length)).floor() %
        _segments.length;
    setState(() {
      _spinning = false;
      _result = _segments[idx];
    });
    widget.onAnswer(
      isCorrect: true,
      score: 1,
      answerJson: {'result': _segments[idx], 'index': idx},
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = themeForCategory('class');

    if (_segments.isEmpty) {
      return GameShell(
        icon: '🎡', label: context.t('auto.spin_the_wheel'), title: '',
        theme: theme, child: Text(context.t('auto.no_segments_configured')),
      );
    }

    return GameShell(
      icon: '🎡', label: context.t('auto.spin_the_wheel'),
      title: (widget.payload['title'] ?? '').toString(),
      theme: theme,
      footer: Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: (_spinning || widget.locked) ? null : _spin,
              style: FilledButton.styleFrom(
                backgroundColor: theme.band,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(_spinning ? context.t('ui.spinning') : context.t('ui.spin').toUpperCase(),
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 15)),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameHint(text: context.t('auto.tap_spin_and_see_what_you_get')),
          const SizedBox(height: 10),
          Center(
            child: SizedBox(
              width: 260,
              height: 260,
              child: AnimatedBuilder(
                animation: _anim,
                builder: (ctx, _) {
                  return Transform.rotate(
                    angle: _anim.value,
                    child: CustomPaint(
                      size: const Size(260, 260),
                      painter: _WheelPainter(segments: _segments, theme: theme),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_result != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.soft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.accent, width: 2),
              ),
              child: Column(
                children: [
                  Text(context.t('auto.result'),
                      style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                          color: theme.dark)),
                  const SizedBox(height: 6),
                  Text(_result!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({required this.segments, required this.theme});
  final List<String> segments;
  final GameTheme theme;

  static const _colors = [
    Color(0xFF4F46E5),
    Color(0xFFE11D48),
    Color(0xFF059669),
    Color(0xFFEA580C),
    Color(0xFF0284C7),
    Color(0xFF7C3AED),
    Color(0xFFCA8A04),
    Color(0xFFDB2777),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    final sweep = 2 * pi / segments.length;

    for (var i = 0; i < segments.length; i++) {
      final paint = Paint()..color = _colors[i % _colors.length];
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * sweep - pi / 2,
        sweep,
        true,
        paint,
      );

      // Label
      final labelAngle = i * sweep + sweep / 2 - pi / 2;
      final labelRadius = radius * 0.65;
      final labelPos = Offset(
        center.dx + labelRadius * cos(labelAngle),
        center.dy + labelRadius * sin(labelAngle),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: segments[i].length > 12
              ? '${segments[i].substring(0, 11)}…'
              : segments[i],
          style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: radius * 0.9);
      tp.paint(canvas, labelPos - Offset(tp.width / 2, tp.height / 2));
    }

    // Center pointer
    canvas.drawCircle(center, 14, Paint()..color = Colors.white);
    canvas.drawCircle(center, 8, Paint()..color = theme.band);
  }

  @override
  bool shouldRepaint(covariant _WheelPainter old) => old.segments != segments;
}
