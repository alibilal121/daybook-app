import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../school/widgets/gamekit/game_kit.dart';
import '../world/broomrider/br_painter.dart';
import '../world/broomrider/br_variants.dart';
import 'game_shared.dart';

/// Port of `SnakeKnowledge.jsx`. Canvas game: flying rider steered by
/// WASD / arrows / swipe. Correct statements grow the comet trail,
/// wrong ones shrink it and cost a heart. Floating enemies chase the
/// rider. Lose when hearts reach 0; win after `correctToWin` correct.
class SnakeKnowledgeGame extends StatefulWidget {
  const SnakeKnowledgeGame({
    super.key,
    required this.payload,
    required this.rtl,
    required this.onAnswer,
    this.locked = false,
    this.riderCode,
    this.riderVariant,
    this.initialHearts,
    this.initialHeartsMax,
    this.onLoseHeart,
  });

  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  final String? riderCode;
  final String? riderVariant;
  final int? initialHearts;
  final int? initialHeartsMax;
  final Future<void> Function()? onLoseHeart;

  @override
  State<SnakeKnowledgeGame> createState() => _SnakeKnowledgeGameState();
}

// ── Flight physics ─────────────────────────────────────────────────
const double _flyAccel = 1700;
const double _flyDrag = 2.6;
const double _flyMax = 340;

class _Bubble {
  _Bubble({
    required this.text,
    required this.ok,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });
  final String text;
  final bool ok;
  final double x, y, w, h;
  double life = 0;
}

class _Enemy {
  _Enemy({
    required this.x,
    required this.y,
    required this.r,
    required this.speed,
    required this.fast,
  });
  double x, y;
  final double r, speed;
  final bool fast;
}

class _Flash {
  _Flash({required this.ok});
  final bool ok;
  double life = 1.0;
}

class _SnakeFrame extends ChangeNotifier {
  double t = 0;
  double w = 0, h = 0;

  List<GameStatement> statements = [];
  List<_Bubble> bubbles = [];
  List<_Enemy> enemies = [];
  List<GameParticle> particles = [];

  double headX = 0, headY = 0;
  double velX = 0, velY = 0;

  bool keyUp = false;
  bool keyDown = false;
  bool keyLeft = false;
  bool keyRight = false;

  int hearts = 3;
  int maxHearts = 3;
  double invuln = 0;

  int score = 0;
  int combo = 0;
  int correctCount = 0;
  int wrongCount = 0;
  int correctToWin = 4;
  int lastMilestone = 0;
  bool finished = false;

  double riderPhase = 0;
  bool riderFacingRight = true;

  double difficulty = 1;
  double nextFastEnemyAt = 8;

  _Flash? flash;
  double shakeAmt = 0;
  bool reducedMotion = false;

  void publish() => notifyListeners();
}

class _SnakeKnowledgeGameState extends State<SnakeKnowledgeGame>
    with SingleTickerProviderStateMixin {
  final _frame = _SnakeFrame();
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    final s = _frame;
    s.maxHearts = widget.initialHeartsMax ?? 3;
    s.hearts = (widget.initialHearts ?? s.maxHearts).clamp(0, s.maxHearts);
    s.correctToWin =
        ((widget.payload['correctToWin'] as num?)?.toInt() ?? 4)
            .clamp(2, 8);

    final raw = normalizeStatements(widget.payload['statements']);
    s.statements = raw.isEmpty
        ? const [
            GameStatement(
              text: 'الحرارة تنتقل من الأسخن إلى الأبرد',
              ok: true,
            ),
            GameStatement(
              text: 'الماء له حرارة نوعية أقل من الحديد',
              ok: false,
            ),
          ]
        : raw;

    _ticker = createTicker(_onTick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reset());
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _reset() {
    final s = _frame;
    s.hearts = (widget.initialHearts ?? s.maxHearts).clamp(0, s.maxHearts);
    s.score = 0;
    s.combo = 0;
    s.invuln = 0;
    s.t = 0;
    s.nextFastEnemyAt = 8 / s.difficulty;
    s.correctCount = 0;
    s.wrongCount = 0;
    s.lastMilestone = 0;
    s.headX = s.w * 0.5;
    s.headY = s.h * 0.5;
    s.velX = 0;
    s.velY = 0;
    s.keyUp = false;
    s.keyDown = false;
    s.keyLeft = false;
    s.keyRight = false;
    s.riderFacingRight = true;
    s.bubbles = [];
    s.enemies = [];
    s.particles = [];
    s.flash = null;
    s.shakeAmt = 0;
    s.finished = false;
    _spawnBubble();
    _spawnBubble();
    _spawnEnemy(false);
    s.publish();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (dt <= 0 || dt > 0.1) return;
    if (_frame.finished || _frame.w == 0) return;
    _update(dt);
    _frame.publish();
  }

  ({double w, double h}) _measure(String text) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    return (w: tp.width + 34, h: 44);
  }

  void _spawnBubble() {
    final s = _frame;
    if (s.statements.isEmpty) return;
    final src = s.statements[GameRand.i(0, s.statements.length - 1)];
    final size = _measure(src.text);
    const margin = 70.0;
    double x = 0, y = 0;
    var tries = 0;
    while (true) {
      x = GameRand.d(margin, math.max(margin + 1, s.w - margin - size.w)) +
          size.w / 2;
      y = GameRand.d(margin, math.max(margin + 1, s.h - margin - size.h)) +
          size.h / 2;
      tries++;
      if (tries >= 12) break;
      final d = math.sqrt(
          (x - s.headX) * (x - s.headX) + (y - s.headY) * (y - s.headY));
      if (d >= 70) break;
    }
    s.bubbles.add(_Bubble(
      text: src.text,
      ok: src.ok,
      x: x,
      y: y,
      w: size.w,
      h: size.h,
    ));
  }

  void _spawnEnemy(bool fast) {
    final s = _frame;
    final edge = GameRand.i(0, 3);
    double x, y;
    switch (edge) {
      case 0:
        x = GameRand.d(0, s.w);
        y = -20;
        break;
      case 1:
        x = s.w + 20;
        y = GameRand.d(0, s.h);
        break;
      case 2:
        x = GameRand.d(0, s.w);
        y = s.h + 20;
        break;
      default:
        x = -20;
        y = GameRand.d(0, s.h);
    }
    s.enemies.add(_Enemy(
      x: x,
      y: y,
      r: fast ? 12 : 16,
      speed: (fast ? 1.15 : 0.55) * s.difficulty,
      fast: fast,
    ));
  }

  void _loseHeart() {
    final s = _frame;
    s.hearts -= 1;
    s.invuln = 1.0;
    widget.onLoseHeart?.call();
  }

  void _update(double dt) {
    final s = _frame;
    s.t += dt;

    // Direction from held keys.
    double ix = 0, iy = 0;
    if (s.keyLeft) ix -= 1;
    if (s.keyRight) ix += 1;
    if (s.keyUp) iy -= 1;
    if (s.keyDown) iy += 1;
    final mag = math.sqrt(ix * ix + iy * iy);
    double tx = 0, ty = 0;
    if (mag > 0) {
      tx = ix / mag;
      ty = iy / mag;
    }

    // Flight model.
    s.velX += tx * _flyAccel * dt;
    s.velY += ty * _flyAccel * dt;
    final drag = math.exp(-_flyDrag * dt);
    s.velX *= drag;
    s.velY *= drag;

    final maxV = (_flyMax + math.min(80, s.score * 2.4)) * s.difficulty;
    final vs = math.sqrt(s.velX * s.velX + s.velY * s.velY);
    if (vs > maxV) {
      s.velX = (s.velX / vs) * maxV;
      s.velY = (s.velY / vs) * maxV;
    }

    s.headX += s.velX * dt;
    s.headY += s.velY * dt;

    // Wall bounce (half speed loss).
    if (s.headX < 0) {
      s.headX = 0;
      s.velX = s.velX.abs() * 0.5;
    }
    if (s.headX > s.w) {
      s.headX = s.w;
      s.velX = -s.velX.abs() * 0.5;
    }
    if (s.headY < 0) {
      s.headY = 0;
      s.velY = s.velY.abs() * 0.5;
    }
    if (s.headY > s.h) {
      s.headY = s.h;
      s.velY = -s.velY.abs() * 0.5;
    }

    if (s.velX.abs() > 12) {
      s.riderFacingRight = s.velX > 0;
    }

    final speed01 = math.min(1.0, vs / maxV);
    s.riderPhase += dt * (1.2 + speed01 * 2.4);

    if (s.invuln > 0) s.invuln -= dt;

    // Bubble collisions.
    for (var i = s.bubbles.length - 1; i >= 0; i--) {
      final b = s.bubbles[i];
      b.life += dt;
      final dx = s.headX - b.x;
      final dy = s.headY - b.y;
      if (dx.abs() < b.w / 2 + 14 && dy.abs() < b.h / 2 + 14) {
        s.bubbles.removeAt(i);
        if (b.ok) {
          s.combo += 1;
          s.correctCount += 1;
          s.score += 1 + (s.combo ~/ 5);
          s.flash = _Flash(ok: true);
          if (s.score > 0 &&
              s.score % 10 == 0 &&
              s.score != s.lastMilestone) {
            s.lastMilestone = s.score;
          }
          if (s.correctCount >= s.correctToWin) {
            _finish(true);
            return;
          }
        } else {
          s.combo = 0;
          s.wrongCount += 1;
          _loseHeart();
          s.flash = _Flash(ok: false);
          if (s.hearts <= 0) {
            _finish(false);
            return;
          }
        }
        _spawnBubble();
      }
    }
    while (s.bubbles.length < 2) {
      _spawnBubble();
    }

    // Enemies chase the rider.
    for (var j = 0; j < s.enemies.length; j++) {
      final en = s.enemies[j];
      final ex = s.headX - en.x;
      final ey = s.headY - en.y;
      final d = math.sqrt(ex * ex + ey * ey);
      final safe = d < 0.001 ? 0.001 : d;
      // Match React's per-frame-ish scaling: (speed * dt * 60 / 16.7)
      en.x += (ex / safe) * en.speed * dt * 60 / 16.7;
      en.y += (ey / safe) * en.speed * dt * 60 / 16.7;
      if (d < en.r + 14 && s.invuln <= 0) {
        s.combo = 0;
        _loseHeart();
        s.flash = _Flash(ok: false);
        s.shakeAmt = math.max(s.shakeAmt, 10);
        if (s.hearts <= 0) {
          _finish(false);
          return;
        }
      }
    }

    if (s.t > s.nextFastEnemyAt && s.score >= 5 && s.enemies.length < 4) {
      _spawnEnemy(true);
      s.nextFastEnemyAt = s.t + 14 / s.difficulty;
    }
    if (s.enemies.length < 3 && GameRand.d(0, 1) < 0.002) {
      _spawnEnemy(false);
    }

    if (s.flash != null) {
      s.flash!.life -= dt * 1.6;
      if (s.flash!.life <= 0) s.flash = null;
    }
    s.shakeAmt *= 0.88;

    for (var i = s.particles.length - 1; i >= 0; i--) {
      final p = s.particles[i];
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 250 * dt;
      p.life -= dt * 1.5;
      if (p.life <= 0) s.particles.removeAt(i);
    }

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
    s.headX = size.width / 2;
    s.headY = size.height / 2;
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
                  final dx = d.localPosition.dx - s.headX;
                  final dy = d.localPosition.dy - s.headY;
                  final m = math.sqrt(dx * dx + dy * dy);
                  if (m < 12) return;
                  s.keyLeft = dx < -12;
                  s.keyRight = dx > 12;
                  s.keyUp = dy < -12;
                  s.keyDown = dy > 12;
                },
                onPanEnd: (_) {
                  final s = _frame;
                  s.keyLeft = false;
                  s.keyRight = false;
                  s.keyUp = false;
                  s.keyDown = false;
                },
                onTapDown: (d) {
                  final s = _frame;
                  final dx = d.localPosition.dx - s.headX;
                  final dy = d.localPosition.dy - s.headY;
                  s.keyLeft = dx < -8;
                  s.keyRight = dx > 8;
                  s.keyUp = dy < -8;
                  s.keyDown = dy > 8;
                },
                onTapUp: (_) {
                  final s = _frame;
                  s.keyLeft = false;
                  s.keyRight = false;
                  s.keyUp = false;
                  s.keyDown = false;
                },
                child: CustomPaint(
                  painter: _SnakePainter(
                    frame: _frame,
                    riderCode: widget.riderCode,
                    riderVariant: widget.riderVariant,
                  ),
                ),
              ),
            ),
            ListenableBuilder(
              listenable: _frame,
              builder: (context, _) {
                final s = _frame;
                return Positioned(
                  top: 8,
                  left: 56,
                  right: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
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
                          '❤️' * s.hearts.clamp(0, s.maxHearts) +
                              '🖤' *
                                  (s.maxHearts - s.hearts.clamp(0, s.maxHearts)),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Row(
                        children: [
                          if (s.combo >= 3) ...[
                            _chip('🔥 ${s.combo}', red: true),
                            const SizedBox(width: 8),
                          ],
                          _chip('${s.score}'),
                        ],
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

  Widget _chip(String text, {bool red = false}) {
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

class _SnakePainter extends CustomPainter {
  _SnakePainter({
    required this.frame,
    required this.riderCode,
    required this.riderVariant,
  }) : super(repaint: frame);

  final _SnakeFrame frame;
  final String? riderCode;
  final String? riderVariant;

  @override
  void paint(Canvas canvas, Size size) {
    if (frame.w == 0 || frame.h == 0) return;

    canvas.save();
    if (frame.shakeAmt > 0.3) {
      canvas.translate(
        GameRand.d(-frame.shakeAmt, frame.shakeAmt),
        GameRand.d(-frame.shakeAmt, frame.shakeAmt),
      );
    }

    // Bubbles.
    for (final b in frame.bubbles) {
      final bob = frame.reducedMotion
          ? 0.0
          : math.sin(b.life * 2.2) * 3;
      canvas.save();
      canvas.translate(b.x, b.y + bob);
      final path = roundRectPath(
          -b.w / 2, -b.h / 2, b.w, b.h, 14);
      canvas.drawPath(
        path,
        Paint()..color = Colors.white.withValues(alpha: 0.94),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFE9E5F4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: b.text,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: Color(0xFF3A3542),
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: b.w - 12);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Enemies.
    for (final en in frame.enemies) {
      canvas.drawCircle(
        Offset(en.x, en.y),
        en.r,
        Paint()..color = en.fast
            ? const Color(0xFFC4534A)
            : const Color(0xFFF2988A),
      );
      canvas.drawCircle(
        Offset(en.x - en.r * 0.35, en.y - en.r * 0.2),
        2.4,
        Paint()..color = const Color(0xFF3A3542),
      );
      canvas.drawCircle(
        Offset(en.x + en.r * 0.35, en.y - en.r * 0.2),
        2.4,
        Paint()..color = const Color(0xFF3A3542),
      );
      canvas.drawLine(
        Offset(en.x - en.r * 0.4, en.y + en.r * 0.4),
        Offset(en.x + en.r * 0.4, en.y + en.r * 0.4),
        Paint()
          ..color = const Color(0xFF3A3542)
          ..strokeWidth = 2,
      );
    }

    // Comet trail + rider.
    final flicker =
        frame.invuln > 0 ? ((frame.t * 10).floor() % 2 == 0) : true;
    if (flicker) {
      final speedV = math.sqrt(frame.velX * frame.velX + frame.velY * frame.velY);
      final safeV = speedV < 0.001 ? 0.001 : speedV;
      final dx = frame.velX / safeV;
      final dy = frame.velY / safeV;
      final trailLen = math.min(120.0, 26 + speedV * 0.18);
      const segments = 16;
      for (var k = segments; k >= 1; k--) {
        final t01 = k / segments;
        final alpha = (1 - t01) * 0.55;
        final r = 4 + (1 - t01) * 12;
        final px = frame.headX - dx * (trailLen * t01 + 8);
        final py = frame.headY - dy * (trailLen * t01 + 8);
        final g = ui.Gradient.radial(
          Offset(px, py),
          r * 2,
          [
            ui.Color.fromRGBO(247, 227, 176, alpha),
            ui.Color.fromRGBO(247, 227, 176, 0),
          ],
          const [0.0, 1.0],
        );
        canvas.drawCircle(
          Offset(px, py),
          r * 2,
          Paint()..shader = g,
        );
      }

      final pitch = (frame.velY / 420).clamp(-0.6, 0.6);
      final roll = (frame.velX / 420).clamp(-0.6, 0.6);
      final bob = frame.reducedMotion
          ? 0.0
          : math.sin(frame.t * 4.2) * 2.5 +
              math.sin(frame.t * 8.6) * 1.2;
      final speed01 = math.min(1.0, speedV / 340);

      _drawRider(
        canvas,
        frame.headX,
        frame.headY + bob,
        math.max(0.55, speed01),
        pitch,
        roll,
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

    // Flash.
    final flash = frame.flash;
    if (flash != null) {
      final color = flash.ok
          ? const Color(0xFF8FCFC0)
              .withValues(alpha: 0.28 * flash.life)
          : const Color(0xFFF2988A)
              .withValues(alpha: 0.32 * flash.life);
      canvas.drawRect(
        Rect.fromLTWH(-20, -20, frame.w + 40, frame.h + 40),
        Paint()..color = color,
      );
    }

    canvas.restore();
  }

  void _drawRider(
    Canvas canvas,
    double x,
    double y,
    double speed01,
    double pitch,
    double roll,
  ) {
    final code = riderCode ?? 'boy';
    final variant = resolveVariant(
      variantKey: riderVariant,
      code: code,
    );

    // Internal bob matches React's drawRider.
    final internalBob =
        math.sin(frame.t * 5.2) * 3 + math.sin(frame.t * 11) * 1;

    canvas.save();
    canvas.translate(x, y + internalBob);
    canvas.scale(0.72, 0.72);
    if (!frame.riderFacingRight) canvas.scale(-1, 1);
    canvas.rotate(pitch * 0.6);
    canvas.rotate(roll * 0.7);
    drawBroomrider(
      canvas,
      0,
      0,
      frame.t,
      frame.riderPhase,
      math.max(0.55, speed01),
      variant: variant,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SnakePainter old) => false;
}
