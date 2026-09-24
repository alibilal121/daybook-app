import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../school/widgets/gamekit/game_kit.dart';
import '../world/broomrider/br_painter.dart';
import '../world/broomrider/br_variants.dart';
import 'game_shared.dart';

/// Port of `AnswerCannon.jsx`. Canvas game: rider rotates a cannon to aim,
/// projectiles fly up, correct bubbles take 3 hits to pop, wrong bubbles
/// cost a hit. Drops below the danger line = lose.
class AnswerCannonGame extends StatefulWidget {
  const AnswerCannonGame({
    super.key,
    required this.payload,
    required this.rtl,
    required this.onAnswer,
    this.locked = false,
    this.riderCode,
    this.riderVariant,
  });

  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  final String? riderCode;
  final String? riderVariant;

  @override
  State<AnswerCannonGame> createState() => _AnswerCannonGameState();
}

class _Bubble {
  _Bubble({
    required this.text,
    required this.correct,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.phase,
  });
  final String text;
  final bool correct;
  double x, y;
  final double w, h;
  final double phase;
  double pop = 0;
  int hits = 0;
  double flash = 0;
}

class _Projectile {
  _Projectile({required this.x, required this.y, required this.vx, required this.vy});
  double x, y;
  final double vx, vy;
}

class _Frame extends ChangeNotifier {
  double t = 0;
  double w = 0, h = 0;
  double dangerY = 0;

  List<GameQuestion> questions = [];
  int qIndex = -1;
  GameQuestion? currentQ;
  List<String> wrongPool = [];

  List<_Bubble> bubbles = [];
  List<_Projectile> projectiles = [];
  List<GameParticle> particles = [];

  double cannonX = 0;
  double cannonY = 0;
  double cannonAngle = 0;
  double cannonTargetAngle = 0;
  double cannonRecoil = 0;

  bool keyLeft = false;
  bool keyRight = false;

  int score = 0;
  int streak = 0;
  int correctCount = 0;
  int wrongCount = 0;
  int correctToWin = 4;
  bool finished = false;

  double accumTimer = 0;
  double fireTimer = 0;
  double warnTimer = 0;
  double fireInterval = 0.3;
  double projSpeed = 625;
  double accumInterval = 5.2;
  int maxBubbles = 8;
  static const double maxAngle = 1.15;

  String currentQuestionText = '';
  bool reducedMotion = false;
  bool riderFacing = true;

  void publish() => notifyListeners();
}

class _AnswerCannonGameState extends State<AnswerCannonGame>
    with TickerProviderStateMixin {
  final _frame = _Frame();
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _frame.maxBubbles = 8;
    _frame.correctToWin =
        (widget.payload['correctToWin'] as num?)?.toInt() ?? 4;
    _frame.correctToWin = _frame.correctToWin.clamp(2, 8);

    final qs = normalizeQuestions(widget.payload['questions']);
    _frame.questions = qs.isEmpty
        ? [
            const GameQuestion(
              q: 'ما رمز الحرارة؟',
              correct: 'q',
              wrong: ['T', 'H', 'C'],
            ),
            const GameQuestion(
              q: 'ما وحدة الحرارة النوعية؟',
              correct: 'J/g°C',
              wrong: ['J/°C', 'g/°C'],
            ),
          ]
        : qs;

    _ticker = createTicker(_onTick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reset();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _reset() {
    final s = _frame;
    s.score = 0;
    s.streak = 0;
    s.t = 0;
    s.fireTimer = 0;
    s.warnTimer = 0;
    s.correctCount = 0;
    s.wrongCount = 0;
    s.projectiles = [];
    s.particles = [];
    s.cannonAngle = 0;
    s.cannonTargetAngle = 0;
    s.cannonRecoil = 0;
    s.qIndex = -1;
    s.finished = false;
    _nextQuestion();
    s.publish();
  }

  void _nextQuestion() {
    final s = _frame;
    s.bubbles = [];
    s.accumTimer = 0;
    if (s.questions.isEmpty) return;
    s.qIndex = (s.qIndex + 1) % s.questions.length;
    final q = s.questions[s.qIndex];
    s.currentQ = q;
    s.currentQuestionText = q.q;
    s.wrongPool = List<String>.from(q.wrong)..shuffle();
    _placeBubble(q.correct, true, 70, 120);
    final startWrong = math.min(3, s.wrongPool.length);
    for (var i = 0; i < startWrong; i++) {
      _placeBubble(s.wrongPool.removeAt(0), false, 70, 150);
    }
  }

  ({double w, double h}) _measureBubble(String text) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = math.max(56.0, tp.width + 30);
    return (w: w, h: w < 70 ? 46 : 40);
  }

  void _placeBubble(String text, bool correct, double y0, double y1) {
    final s = _frame;
    final size = _measureBubble(text);
    double x = 0, y = 0;
    var tries = 0;
    while (true) {
      x = GameRand.d(size.w / 2 + 16,
          math.max(size.w / 2 + 17, s.w - size.w / 2 - 16));
      y = GameRand.d(y0, math.max(y0 + 1, y1));
      tries++;
      if (tries >= 20) break;
      var collides = false;
      for (final b in s.bubbles) {
        final d = math.sqrt((b.x - x) * (b.x - x) + (b.y - y) * (b.y - y));
        if (d < (b.w + size.w) / 2 * 0.55) {
          collides = true;
          break;
        }
      }
      if (!collides) break;
    }
    s.bubbles.add(_Bubble(
      text: text,
      correct: correct,
      x: x,
      y: y,
      w: size.w,
      h: size.h,
      phase: GameRand.d(0, 6),
    ));
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (dt <= 0 || dt > 0.1) return;
    if (_frame.finished) return;
    _update(dt);
    _frame.publish();
  }

  void _update(double dt) {
    final s = _frame;
    s.t += dt;

    if (s.keyLeft) s.cannonTargetAngle -= 3.2 * dt;
    if (s.keyRight) s.cannonTargetAngle += 3.2 * dt;
    s.cannonTargetAngle = s.cannonTargetAngle.clamp(-_Frame.maxAngle, _Frame.maxAngle);
    s.cannonAngle += (s.cannonTargetAngle - s.cannonAngle) * math.min(1, dt * 10);
    s.cannonRecoil *= 0.85;

    s.fireTimer -= dt;
    if (s.fireTimer <= 0) {
      s.fireTimer = s.fireInterval;
      s.cannonRecoil = 6;
      final bx = s.cannonX + math.sin(s.cannonAngle) * 48;
      final by = s.cannonY - math.cos(s.cannonAngle) * 48;
      s.projectiles.add(_Projectile(
        x: bx,
        y: by,
        vx: math.sin(s.cannonAngle) * s.projSpeed,
        vy: -math.cos(s.cannonAngle) * s.projSpeed,
      ));
      spawnParticles(s.particles, bx, by, '232,199,122', 3);
    }

    for (final b in s.bubbles) {
      if (b.flash > 0) b.flash = math.max(0, b.flash - dt);
    }

    // Projectiles with sub-stepped collision.
    for (var i = s.projectiles.length - 1; i >= 0; i--) {
      final p = s.projectiles[i];
      const substeps = 4;
      final subDt = dt / substeps;
      var consumed = false;
      for (var k = 0; k < substeps && !consumed; k++) {
        p.x += p.vx * subDt;
        p.y += p.vy * subDt;
        for (var j = 0; j < s.bubbles.length; j++) {
          final b = s.bubbles[j];
          if (b.pop > 0) continue;
          if ((p.x - b.x).abs() < b.w / 2 &&
              (p.y - b.y).abs() < b.h / 2) {
            consumed = true;
            b.hits += 1;
            b.flash = 0.35;
            if (b.correct) {
              if (b.hits < 3) {
                spawnParticles(s.particles, p.x, p.y, '247,227,176',
                    s.reducedMotion ? 4 : 12);
              } else {
                b.pop = 0.001;
                s.streak += 1;
                s.correctCount += 1;
                s.score += 1 + (s.streak ~/ 5);
                spawnParticles(s.particles, b.x, b.y, '143,207,192',
                    s.reducedMotion ? 6 : 22);
                if (s.correctCount >= s.correctToWin) {
                  _finish(true);
                  return;
                }
                Future.delayed(const Duration(milliseconds: 460), () {
                  if (!mounted || _frame.finished) return;
                  _nextQuestion();
                  _frame.publish();
                });
              }
            } else {
              s.wrongCount += 1;
              spawnParticles(s.particles, p.x, p.y, '201,196,217',
                  s.reducedMotion ? 3 : 8);
            }
            break;
          }
        }
      }
      if (consumed || p.y < -10 || p.x < -10 || p.x > s.w + 10) {
        s.projectiles.removeAt(i);
      }
    }

    // Bubble drift + acceleration.
    s.accumTimer += dt;
    if (s.accumTimer >= s.accumInterval) {
      s.accumTimer = 0;
      for (final b in s.bubbles) {
        if (b.pop <= 0) b.y += 40;
      }
      final active = s.bubbles.where((b) => b.pop <= 0).length;
      if (active < s.maxBubbles) {
        final w = s.wrongPool.isNotEmpty
            ? s.wrongPool.removeAt(0)
            : _genericDecoy();
        _placeBubble(w, false, 70, 95);
      }
    }
    for (final b in s.bubbles) {
      if (b.pop > 0) {
        b.pop += dt * 3;
      } else {
        b.y += 7.0 * dt;
      }
    }
    s.bubbles.removeWhere((b) => b.pop >= 1);

    double lowest = 0;
    for (final b in s.bubbles) {
      if (b.pop <= 0) lowest = math.max(lowest, b.y + b.h / 2);
    }
    final closeness =
        math.max(0, (lowest - (s.dangerY - 140)) / 140);
    s.warnTimer -= dt;
    if (closeness > 0.6 && s.warnTimer <= 0) {
      s.warnTimer = 1.1;
    }
    if (lowest >= s.dangerY) {
      _finish(false);
      return;
    }

    // Particles.
    for (var i = s.particles.length - 1; i >= 0; i--) {
      final p = s.particles[i];
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 300 * dt;
      p.life -= dt * 1.6;
      if (p.life <= 0) s.particles.removeAt(i);
    }

    // Ambient.
  }

  String _genericDecoy() {
    const bank = ['ثابت', 'صفر', 'لانهاية', 'متغير'];
    return bank[GameRand.i(0, bank.length - 1)];
  }

  void _finish(bool correct) {
    final s = _frame;
    if (s.finished) return;
    s.finished = true;
    final total = s.correctCount + s.wrongCount;
    widget.onAnswer(
      isCorrect: correct,
      score: s.score.toDouble(),
      answerJson: {
        'correctCount': s.correctCount,
        'total': total,
      },
    );
    s.publish();
  }

  void _layout(Size size) {
    final s = _frame;
    s.w = size.width;
    s.h = size.height;
    s.dangerY = size.height - 110;
    s.cannonX = size.width / 2;
    s.cannonY = size.height - 42;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (_frame.w != size.width || _frame.h != size.height) {
          _layout(size);
        }
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (d) {
                  final s = _frame;
                  final dx = d.localPosition.dx - s.cannonX;
                  final dy = d.localPosition.dy - s.cannonY;
                  final a = math.atan2(dx, -dy);
                  s.cannonTargetAngle =
                      a.clamp(-_Frame.maxAngle, _Frame.maxAngle);
                },
                onTapDown: (d) {
                  final s = _frame;
                  final dx = d.localPosition.dx - s.cannonX;
                  final dy = d.localPosition.dy - s.cannonY;
                  final a = math.atan2(dx, -dy);
                  s.cannonTargetAngle =
                      a.clamp(-_Frame.maxAngle, _Frame.maxAngle);
                },
                child: CustomPaint(
                  painter: _CannonPainter(
                    frame: _frame,
                    riderVariant: widget.riderVariant,
                    riderCode: widget.riderCode,
                  ),
                ),
              ),
            ),
            // HUD
            ListenableBuilder(
              listenable: _frame,
              builder: (context, _) {
                return Positioned(
                  top: 8,
                  left: 56,
                  right: 16,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              _hudChip('${_frame.score}'),
                              if (_frame.streak >= 3) ...[
                                const SizedBox(width: 8),
                                _hudChip('🔥 ${_frame.streak}', red: true),
                              ],
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x22000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          _frame.currentQuestionText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF3A3542),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _hudChip(String text, {bool red = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          color: red ? const Color(0xFFEF4444) : Colors.black87,
        ),
      ),
    );
  }
}

class _CannonPainter extends CustomPainter {
  _CannonPainter({
    required this.frame,
    required this.riderVariant,
    required this.riderCode,
  }) : super(repaint: frame);

  final _Frame frame;
  final String? riderVariant;
  final String? riderCode;

  @override
  void paint(Canvas canvas, Size size) {
    if (frame.w == 0 || frame.h == 0) return;

    // Ambient blobs.
    // Danger line.
    canvas.drawLine(
      Offset(0, frame.dangerY),
      Offset(frame.w, frame.dangerY),
      Paint()
        ..color = const Color(0x80F2988A)
        ..strokeWidth = 2,
    );

    // Bubbles.
    for (final b in frame.bubbles) {
      final sc = b.pop > 0 ? math.max(0.0, 1 - b.pop) : 1.0;
      if (sc <= 0) continue;
      canvas.save();
      canvas.translate(b.x, b.y);
      final scale = sc + (b.pop > 0 ? 0.6 : 0.0);
      canvas.scale(scale, scale);
      final bob = (frame.reducedMotion || b.pop > 0)
          ? 0.0
          : math.sin(frame.t * 1.6 + b.phase) * 3;
      canvas.translate(0, bob);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: b.w,
        height: b.h,
      );
      final path = roundRectPath(
        rect.left, rect.top, rect.width, rect.height, 14);
      canvas.drawPath(
        path,
        Paint()
          ..color = b.pop > 0
              ? const Color(0xFFB7E3D6)
              : Colors.white.withValues(alpha: 0.95),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFE9E5F4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      if (b.flash > 0) {
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFFFFE9A8)
                .withValues(alpha: b.flash * 2),
        );
      }
      final tp = TextPainter(
        text: TextSpan(
          text: b.text,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: Color(0xFF3A3542),
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: b.w - 12);
      tp.paint(
        canvas,
        Offset(-tp.width / 2, -tp.height / 2),
      );
      canvas.restore();
    }

    // Projectiles.
    for (final p in frame.projectiles) {
      canvas.drawCircle(
        Offset(p.x, p.y),
        5,
        Paint()..color = const Color(0xFFE8C77A),
      );
    }

    // Particles.
    for (final p in frame.particles) {
      canvas.drawCircle(
        Offset(p.x, p.y),
        3,
        Paint()..color = p.uiColor.withValues(alpha: p.life.clamp(0.0, 1.0)),
      );
    }

    // Cannon — rider rotated to aim.
    canvas.save();
    canvas.translate(frame.cannonX, frame.cannonY);
    canvas.rotate(frame.cannonAngle - math.pi / 2);
    final push = 14 - frame.cannonRecoil;
    _drawRider(canvas, push, 0, frame.t);
    canvas.restore();
  }

  void _drawRider(Canvas canvas, double x, double y, double t) {
    final code = riderCode ?? 'boy';
    final variant = resolveVariant(
      variantKey: riderVariant,
      code: code,
    );
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(0.72, 0.72);
    drawBroomrider(
      canvas,
      0,
      0,
      t,
      0,
      0.55,
      variant: variant,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CannonPainter old) => false;
}
