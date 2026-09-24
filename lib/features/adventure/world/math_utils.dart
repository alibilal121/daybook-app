import 'dart:math' as math;
import 'dart:ui';

/// Ported from `engine/math.js` — minus authHeaders (Flutter uses ApiClient).
double clamp(double v, double a, double b) => v < a ? a : (v > b ? b : v);

double lerp(double a, double b, double t) => a + (b - a) * t;

/// Deterministic PRNG, bit-exact with the JS mulberry32 reference
/// implementation (32-bit `Math.imul` is emulated via split 16-bit
/// halves). Used for cloud/bird scatter; book layout uses sin/cos
/// formulas instead of RNG.
class Mulberry32 {
  int _a;
  Mulberry32(int seed) : _a = seed & 0xFFFFFFFF;

  /// 32-bit integer multiply, same semantics as JS Math.imul.
  /// Dart's native int is 64-bit signed, so a direct product of two
  /// 32-bit values can overflow. Split into 16-bit halves.
  static int _imul(int a, int b) {
    a &= 0xFFFFFFFF;
    b &= 0xFFFFFFFF;
    final aLo = a & 0xFFFF;
    final aHi = (a >> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    final bHi = (b >> 16) & 0xFFFF;
    final lo = aLo * bLo;
    final mid = aLo * bHi + aHi * bLo;
    return (lo + (mid << 16)) & 0xFFFFFFFF;
  }

  /// Faithful port of the reference mulberry32.
  double next() {
    _a = (_a + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _imul(_a ^ (_a >> 15), 1 | _a);
    t = ((t + _imul(t ^ (t >> 7), 61 | t)) & 0xFFFFFFFF) ^ t;
    return ((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0;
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
