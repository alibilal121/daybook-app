import 'dart:math' as math;
import 'dart:ui';

/// Ported from `engine/math.js` — minus authHeaders (Flutter uses ApiClient).
double clamp(double v, double a, double b) => v < a ? a : (v > b ? b : v);

double lerp(double a, double b, double t) => a + (b - a) * t;

/// Deterministic PRNG. Not bit-exact with JS mulberry32 but stable across
/// launches and good enough for cloud/bird scatter. Books use math formulas
/// (sin/cos), not RNG, so book layout IS exact.
class Mulberry32 {
  int _a;
  Mulberry32(int seed) : _a = seed & 0xFFFFFFFF;
  double next() {
    _a = (_a * 1664525 + 1013904223) & 0xFFFFFFFF;
    return _a / 4294967296.0;
  }
}

Color hexToColor(String? hex, {Color fallback = const Color(0xFFB8862F)}) {
  if (hex == null || hex.isEmpty) return fallback;
  var h = hex.replaceFirst('#', '');
  if (h.length == 3) {
    h = h.split('').map((c) => '$c$c').join();
  }
  final n = int.tryParse(h, radix: 16);
  if (n == null) return fallback;
  return Color(0xFF000000 | n);
}

/// Linear mix between two colors, t in 0..1.
Color mixColor(Color a, Color b, double t) => Color.lerp(a, b, t) ?? a;

/// Consistent bob offset for a book, given its index.
double bookBob(int i) => i * 1.37;

/// Book world position from `buildWorld` in world.js.
math.Point<double> bookPosition(int i) {
  final x = 500 + i * 780 + math.sin(i * 1.1) * 90;
  final y = math.sin(i * 0.72) * 160 + (i % 2 == 1 ? 70 : -70);
  return math.Point<double>(x, y);
}
