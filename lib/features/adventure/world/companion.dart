import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

/// Ported from `engine/companion.js`. A floating wisp that follows the
/// rider. The JS version has empty LINES_EN / LINES_AR arrays, so it
/// never actually fires a thought bubble — this port preserves that.
/// When you populate the line banks, the bubble rendering activates.

// Fill these in when the writer has copy ready.
const _linesEn = <String, List<String>>{
  'unlocked': <String>[],
  'locked':   <String>[],
  'arrive':   <String>[],
};
const _linesAr = <String, List<String>>{
  'unlocked': <String>[],
  'locked':   <String>[],
  'arrive':   <String>[],
};

class _State {
  bool wasNear = false;
  DateTime? lastFire;
  String line = '';
  DateTime? lineAt;
  Duration lineDuration = const Duration(seconds: 4);
  Duration cooldown = const Duration(seconds: 6);
  bool nearbyLocked = false;
}

final _state = _State();

String _pickLine(String category, bool isAr) {
  final bank = (isAr ? _linesAr : _linesEn)[category];
  if (bank == null || bank.isEmpty) return '';
  return bank[(math.Random().nextDouble() * bank.length).floor()];
}

class NearBook {
  final bool unlocked;
  final bool locked;
  final Color accent;
  final bool isAr;
  const NearBook({
    required this.unlocked,
    required this.locked,
    required this.accent,
    this.isAr = false,
  });
}

/// Draw the wisp. `px/py` = rider's screen center, `t` = elapsed seconds.
void drawCompanion(
  Canvas ctx,
  double px,
  double py,
  double t,
  NearBook? near,
) {
  final bob = math.sin(t * 1.6) * 4;
  final driftX = math.sin(t * 0.9) * 6;
  final cx = px + 46 + driftX;
  final cy = py - 46 + bob;

  // Proximity qualification
  final isNear = near != null && (near.unlocked || near.locked);
  final now = DateTime.now();
  if (isNear &&
      !_state.wasNear &&
      (_state.lastFire == null ||
          now.difference(_state.lastFire!) > _state.cooldown)) {
    if (math.Random().nextDouble() < 0.60) {
      final cat = near.locked ? 'locked' : 'unlocked';
      _state.line = _pickLine(cat, near.isAr);
      _state.lineAt = now;
      _state.lastFire = now;
    }
  }
  _state.wasNear = isNear;

  final accent = near?.accent ?? const Color(0xFFE8C87A);
  final auraR = 22 + math.sin(t * 2.2) * 3;

  // Soft glow
  ctx.save();
  final auraRect = Rect.fromCircle(center: Offset(cx, cy), radius: auraR * 2.4);
  final aura = RadialGradient(
    colors: [
      accent.withValues(alpha: 0.55),
      accent.withValues(alpha: 0.20),
      const Color(0x00000000),
    ],
    stops: const [0.0, 0.55, 1.0],
  ).createShader(auraRect);
  ctx.drawCircle(Offset(cx, cy), auraR * 2.4, Paint()..shader = aura);

  // Core
  final coreRect = Rect.fromCircle(center: Offset(cx, cy), radius: 7);
  final coreGrad = RadialGradient(
    center: const Alignment(-0.4, -0.4),
    colors: [
      const Color(0xFFFFFADC),
      Color.fromRGBO(
        math.min(255, (accent.r * 255).round() + 40),
        math.min(255, (accent.g * 255).round() + 30),
        math.min(255, (accent.b * 255).round() + 30),
        0.95,
      ),
      accent.withValues(alpha: 0.85),
    ],
    stops: const [0.0, 0.6, 1.0],
  ).createShader(coreRect);
  ctx.drawCircle(Offset(cx, cy), 7, Paint()..shader = coreGrad);

  // Inner sparkle
  final sp = 0.6 + 0.4 * math.sin(t * 4);
  final sparkle = Paint()
    ..color = Colors.white.withValues(alpha: sp)
    ..strokeWidth = 0.9
    ..strokeCap = StrokeCap.round;
  const sl = 4.5;
  ctx.drawLine(Offset(cx - sl, cy), Offset(cx + sl, cy), sparkle);
  ctx.drawLine(Offset(cx, cy - sl), Offset(cx, cy + sl), sparkle);

  ctx.restore();
}

/// Fire an arrival line — safe to call from the arrival-unlock effect.
void companionAnnounceArrival(bool isAr) {
  _state.line = _pickLine('arrive', isAr);
  _state.lineAt = DateTime.now();
  _state.lastFire = DateTime.now();
}

/// Reset — used when the world reloads.
void resetCompanion() {
  _state.wasNear = false;
  _state.lastFire = null;
  _state.line = '';
}
