import 'dart:math' as math;
import 'dart:ui' as ui;

/// Shared helpers for the three adventure canvas games.
/// Port of `src/components/lesson-renderer/games/gameShared.js`.
class GameRand {
  GameRand._();
  static final _rng = math.Random();
  static double d(double a, double b) => a + _rng.nextDouble() * (b - a);
  static int i(int a, int b) => a + _rng.nextInt(b - a + 1);
}

/// Normalized statement — matches React's `{ text, ok }`.
class GameStatement {
  const GameStatement({required this.text, required this.ok});
  final String text;
  final bool ok;
}

/// Normalized question — matches React's `{ q, correct, wrong[] }`.
class GameQuestion {
  const GameQuestion({
    required this.q,
    required this.correct,
    required this.wrong,
  });
  final String q;
  final String correct;
  final List<String> wrong;
}

List<GameStatement> normalizeStatements(dynamic raw) {
  if (raw == null) return const [];
  final list = raw is List ? raw : [raw];
  final out = <GameStatement>[];
  for (final s in list) {
    if (s is String) {
      final t = s.trim();
      if (t.isNotEmpty) out.add(GameStatement(text: t, ok: true));
    } else if (s is Map) {
      final text = (s['text'] ?? '').toString().trim();
      if (text.isEmpty) continue;
      out.add(GameStatement(text: text, ok: s['ok'] == true));
    }
  }
  return out;
}

List<GameQuestion> normalizeQuestions(dynamic raw) {
  if (raw == null) return const [];
  final list = raw is List ? raw : [raw];
  final out = <GameQuestion>[];
  for (final q in list) {
    if (q is! Map) continue;
    final question =
        (q['q'] ?? q['question'] ?? '').toString().trim();
    final correct = (q['correct'] ?? '').toString().trim();
    final wrongRaw = q['wrong'];
    final wrong = <String>[];
    if (wrongRaw is List) {
      for (final w in wrongRaw) {
        if (w is String && w.trim().isNotEmpty) wrong.add(w.trim());
      }
    }
    if (question.isEmpty || correct.isEmpty || wrong.isEmpty) continue;
    out.add(GameQuestion(q: question, correct: correct, wrong: wrong));
  }
  return out;
}

/// Rounded-rect path — direct port of the JS `roundRect`.
ui.Path roundRectPath(double x, double y, double w, double h, double r) {
  final rr = math.min(r, math.min(w / 2, h / 2));
  final p = ui.Path()
    ..moveTo(x + rr, y)
    ..lineTo(x + w - rr, y)
    ..arcToPoint(ui.Offset(x + w, y + rr),
        radius: ui.Radius.circular(rr))
    ..lineTo(x + w, y + h - rr)
    ..arcToPoint(ui.Offset(x + w - rr, y + h),
        radius: ui.Radius.circular(rr))
    ..lineTo(x + rr, y + h)
    ..arcToPoint(ui.Offset(x, y + h - rr),
        radius: ui.Radius.circular(rr))
    ..lineTo(x, y + rr)
    ..arcToPoint(ui.Offset(x + rr, y),
        radius: ui.Radius.circular(rr))
    ..close();
  return p;
}

/// One ambient background blob (soft circle drifting behind the game).
class AmbientBlob {
  AmbientBlob({
    required this.x,
    required this.y,
    required this.r,
    required this.dx,
    required this.dy,
    required this.color,
  });
  double x;
  double y;
  final double r;
  final double dx;
  final double dy;
  final ui.Color color;

  void tick(bool reducedMotion) {
    if (reducedMotion) return;
    x += dx / 60;
    y += dy / 60;
    if (x < -r) x = 1 + r;
    if (x > 1 + r) x = -r;
    if (y < -r) y = 1 + r;
    if (y > 1 + r) y = -r;
  }
}

List<AmbientBlob> makeAmbient(double w, double h) {
  const colors = [
    ui.Color(0xFFEEE9F8),
    ui.Color(0xFFE7F1EC),
    ui.Color(0xFFFBEFE9),
  ];
  return List.generate(5, (i) {
    return AmbientBlob(
      x: GameRand.d(0, w),
      y: GameRand.d(0, h),
      r: 60 + GameRand.d(0, 70),
      dx: (GameRand.d(0, 1) - 0.5) * 8,
      dy: (GameRand.d(0, 1) - 0.5) * 8,
      color: colors[i % 3],
    );
  });
}

/// Particle — velocity, life, color. Color is stored as "r,g,b" string
/// so it can be plugged straight into a Paint like the JS `rgb(...)`.
class GameParticle {
  GameParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.color,
  });
  double x, y, vx, vy, life;
  final String color;

  ui.Color get uiColor {
    final parts = color.split(',');
    return ui.Color.fromARGB(
      255,
      int.tryParse(parts[0]) ?? 255,
      int.tryParse(parts[1]) ?? 255,
      int.tryParse(parts[2]) ?? 255,
    );
  }
}

void spawnParticles(
  List<GameParticle> out,
  double x,
  double y,
  String color,
  int n,
) {
  for (var i = 0; i < n; i++) {
    final a = GameRand.d(0, math.pi * 2);
    final sp = GameRand.d(60, 220);
    out.add(GameParticle(
      x: x,
      y: y,
      vx: math.cos(a) * sp,
      vy: math.sin(a) * sp,
      life: 1,
      color: color,
    ));
  }
}
