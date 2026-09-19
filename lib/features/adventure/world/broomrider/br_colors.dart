import 'package:flutter/material.dart';

/// Ported from the JS hex utilities in broomrider.js.
/// Dart Color natively supports alpha, so `withAlpha` becomes `.withValues`.
Color darken(Color c, [int amt = 24]) {
  final r = (c.r * 255).round() - amt;
  final g = (c.g * 255).round() - amt;
  final b = (c.b * 255).round() - amt;
  return Color.fromARGB(255, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255));
}

Color lighten(Color c, [int amt = 24]) {
  final r = (c.r * 255).round() + amt;
  final g = (c.g * 255).round() + amt;
  final b = (c.b * 255).round() + amt;
  return Color.fromARGB(255, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255));
}

Color withAlpha(Color c, double a) => c.withValues(alpha: a);
