import 'dart:math' as math;

/// Rig constants from broomrider.js lines 62-66.
const double kHipY      = -12;
const double kBroomY    = 2;
const double kShoulderY = -24;
const double kHeadY     = -36;
const double kHeadR     = 9.5;

/// Ported from `toHipSpace()` — undo the lean so hands stay glued to the handle.
({double x, double y}) toHipSpace(double wx, double wy, double lean) {
  final dx = wx;
  final dy = wy - kHipY;
  final c = math.cos(lean);
  final s = math.sin(lean);
  return (x: dx * c + dy * s, y: -dx * s + dy * c);
}
