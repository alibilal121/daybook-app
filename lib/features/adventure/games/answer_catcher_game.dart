import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../school/widgets/gamekit/game_kit.dart';
import '../world/broomrider/br_painter.dart';
import '../world/broomrider/br_variants.dart';
import 'game_shared.dart';

/// Port of `AnswerCatcher.jsx`. Canvas game: rider slides left/right at
/// the bottom, correct/incorrect statements fall from the top. Catching
/// a correct one refills hearts and builds combo; catching a wrong one
/// costs a heart and shakes the screen. Lose when hearts reach 0; win
/// after `correctToWin` correct catches.
class AnswerCatcherGame extends StatefulWidget {
  const AnswerCatcherGame({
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

  /// Live hearts + cap from `/adventure/hearts`. When null, falls back to
  /// 3 / 5 like React's lesson-mode default.
  final int? initialHearts;
  final int? initialHeartsMax;

  /// Called once per wrong catch in adventure mode — the parent should
  /// POST `/adventure/hearts/lose` and refresh its own HUD.
  final Future<void> Function()? onLoseHeart;

  @override
  State<AnswerCatcherGame> createState() => _AnswerCatcherGameState();
}

class _FallingItem {
  _FallingItem({
    required this.text,
    required this.ok,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.speed,
  });
  final String text;
  final bool ok;
  double x, y;
  final double w, h, speed;
}

class _Flash {
  _Flash({required this.ok});
  final bool ok;
  double life = 1.0;
}

class _CatcherFrame extends ChangeNotifier {
  double t = 0;
  double w = 0, h = 0;

  List<GameStatement> statements = [];
  List<_FallingItem> items = [];
  List<GameParticle> particles = [];

  double playerX = 0;
  double playerY = 0;
  double playerVx = 0;
  double playerScale = 1;
  double playerTargetScale = 1;

  bool keyLeft = false;
  bool keyRight = false;
  bool riderFacingRight = true;
  double riderPhase = 0;

  int score = 0;
  int power = 3;
  int maxPower = 5;
  int combo = 0;
  int correctCount = 0;
  int wrongCount = 0;
  int correctToWin = 4;
  int lastMilestone = 0;
  bool finished = false;

  double difficulty = 1;
  double fallSpeed = 55;
  double spawnTimer = 0;
  double shakeAmt = 0;
  _Flash? flash;
  bool reducedMotion = false;

  void publish() => notifyListeners();
}

class _AnswerCatcherGameState extends State<AnswerCatcherGame>
    with SingleTickerProviderStateMixin {
  final _frame = _CatcherFrame();
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    final s = _frame;
    s.maxPower = widget.initialHeartsMax ?? 5;
    s.power = (widget.initialHearts ?? 3).clamp(0, s.maxPower);
    s.correctToWin =
        ((widget.payload['correctToWin'] as num?)?.toInt() ?? 4)
            .clamp(2, 8);

    final rawStatements = normalizeStatements(widget.payload['statements']);
    s.statements = rawStatements.isEmpty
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
        : rawStatements;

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
    s.score = 0;
    s.power = (widget.initialHearts ?? 3).clamp(0, s.maxPower);
    s.combo = 0;
    s.fallSpeed = 55;
    s.t = 0;
    s.correctCount = 0;
    s.wrongCount = 0;
    s.lastMilestone = 0;
    s.items = [];
    s.particles = [];
    s.playerX = s.w / 2;
    s.playerVx = 0;
    s.playerScale = 1;
    s.playerTargetScale = 1;
    s.spawnTimer = 0;
    s.flash = null;
    s.shakeAmt = 0;
    s.finished = false;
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
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    return (w: tp.width + 28, h: 38);
  }

  void _spawnItem() {
    final s = _frame;
    if (s.statements.isEmpty) return;
    final src = s.statements[GameRand.i(0, s.statements.length - 1)];
    final size = _measure(src.text);
    final margin = size.w / 2 + 10;
    double x = 0;
    var tries = 0;
    while (true) {
      x = GameRand.d(
          margin, math.max(margin + 1, s.w - margin));
      tries++;
      if (tries >= 10) break;
      var collides = false;
      for (final it in s.items) {
        if (it.y < 80 && (it.x - x).abs() < size.w * 0.7) {
          collides = true;
          break;
        }
      }
      if (!collides) break;
    }
    s.items.add(_FallingItem(
      text: src.text,
      ok: src.ok,
      x: x,
      y: -30,
      w: size.w,
      h: size.h,
      speed: s.fallSpeed * s.difficulty + GameRand.d(-8, 12),
    ));
  }

  void _update(double dt) {
    final s = _frame;
    s.t += dt;
    s.fallSpeed = 55 + math.min(85, s.score * 2.4);

    const acc = 1116.0;
    if (s.keyLeft) s.playerVx -= acc * dt;
    if (s.keyRight) s.playerVx += acc * dt;

    // Match React's `vx *= 0.90` per-frame damping, framerate-independent.
    s.playerVx *= math.pow(0.90, dt * 60).toDouble();
    s.playerX += s.playerVx * dt;
    final half = 34 * s.playerScale;
    s.playerX = s.playerX.clamp(half, s.w - half);

    s.playerTargetScale = 0.7 + (s.power / s.maxPower) * 0.68;
    s.playerScale +=
        (s.playerTargetScale - s.playerScale) * math.min(1, dt * 6);

    final sp01 = math.min(1.0, s.playerVx.abs() / 300);
    s.riderPhase += dt * (1 + sp01 * 1.2);
    if (s.playerVx.abs() > 15) {
      s.riderFacingRight = s.playerVx > 0;
    }

    // Spawn.
    s.spawnTimer -= dt;
    final maxOn = (s.score > 10 ? 3 : 2) + (s.difficulty > 1 ? 1 : 0);
    if (s.spawnTimer <= 0 && s.items.length < maxOn) {
      _spawnItem();
      s.spawnTimer = GameRand.d(0.85, 1.5) / s.difficulty;
    }

    // Catch check.
    final pTop = s.playerY - 30 * s.playerScale;
    for (var i = s.items.length - 1; i >= 0; i--) {
      final it = s.items[i];
      it.y += it.speed * dt;

      final caught = it.y + it.h / 2 > pTop &&
          it.y - it.h / 2 < s.playerY + 26 * s.playerScale &&
          (it.x - s.playerX).abs() < half + it.w / 2 * 0.55;
      if (caught) {
        s.items.removeAt(i);
        if (it.ok) {
          s.power = math.min(s.maxPower, s.power + 1);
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
          s.power = math.max(0, s.power - 1);
          s.combo = 0;
          s.wrongCount += 1;
          s.flash = _Flash(ok: false);
          s.shakeAmt = math.max(s.shakeAmt, 7);
          widget.onLoseHeart?.call();
          if (s.power <= 0) {
            _finish(false);
            return;
          }
        }
        continue;
      }
      if (it.y - it.h / 2 > s.h + 20) s.items.removeAt(i);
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
    s.playerY = size.height - 70;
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
                onHorizontalDragUpdate: (d) {
                  final s = _frame;
                  s.playerVx = d.primaryDelta! * 40;
                },
                onTapDown: (d) {
                  final s = _frame;
                  s.playerVx = (d.localPosition.dx - s.playerX) * 6;
                },
                child: CustomPaint(
                  painter: _CatcherPainter(
                    frame: _frame,
                    riderCode: widget.riderCode,
                    riderVariant: widget.riderVariant,
                  ),
                ),
              ),
            ),
            // HUD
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
                          '★' * s.power.clamp(0, s.maxPower) +
                              '☆' *
                                  (s.maxPower - s.power.clamp(0, s.maxPower)),
                          style: const TextStyle(fontSize: 14),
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

class _CatcherPainter extends CustomPainter {
  _CatcherPainter({
    required this.frame,
    required this.riderCode,
    required this.riderVariant,
  }) : super(repaint: frame);

  final _CatcherFrame frame;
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

    // Falling items.
    for (final it in frame.items) {
      final path = roundRectPath(
        it.x - it.w / 2,
        it.y - it.h / 2,
        it.w,
        it.h,
        12,
      );
      canvas.drawPath(
        path,
        Paint()..color = Colors.white.withValues(alpha: 0.95),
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
          text: it.text,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: Color(0xFF3A3542),
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: it.w - 12);
      tp.paint(canvas, Offset(it.x - tp.width / 2, it.y - tp.height / 2));
    }

    // Rider — reused from broomrider painter.
    canvas.save();
    canvas.translate(frame.playerX, frame.playerY);
    canvas.scale(frame.playerScale, frame.playerScale);
    if (!frame.riderFacingRight) canvas.scale(-1, 1);
    _drawRider(canvas, frame.t, frame.riderPhase);
    canvas.restore();

    // Particles.
    for (final p in frame.particles) {
      canvas.drawCircle(
        Offset(p.x, p.y),
        3,
        Paint()..color = p.uiColor.withValues(alpha: p.life.clamp(0.0, 1.0)),
      );
    }

    // Flash overlay.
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

  void _drawRider(Canvas canvas, double t, double phase) {
    final code = riderCode ?? 'boy';
    final variant = resolveVariant(
      variantKey: riderVariant,
      code: code,
    );
    drawBroomrider(
      canvas,
      0,
      0,
      t,
      phase,
      math.min(1.0, frame.playerVx.abs() / 300),
      variant: variant,
    );
  }

  @override
  bool shouldRepaint(covariant _CatcherPainter old) => false;
}
