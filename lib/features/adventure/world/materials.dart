import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'math_utils.dart';

/// Ported from `engine/materials.js`. Storage helpers + crystal shape
/// mapping + `drawBookCrystal`.
const _kMaterialKey = 'adventure_material';

Future<String?> readStoredMaterial() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kMaterialKey);
  } catch (_) {
    return null;
  }
}

Future<void> storeMaterial(String id) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMaterialKey, id);
  } catch (_) {}
}

Future<void> clearStoredMaterial() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kMaterialKey);
  } catch (_) {}
}

/// Deterministic small shape variety per subject.
String shapeForSubject(String subjectCode) {
  const shapes = ['hex', 'diamond', 'teardrop', 'octagon'];
  var h = 0;
  for (var i = 0; i < subjectCode.length; i++) {
    h = (h * 31 + subjectCode.codeUnitAt(i)) & 0x7FFFFFFF;
  }
  return shapes[h % shapes.length];
}

/// A small crystal in the book's accent color.
/// Called from ChooseStage and the world.
void drawBookCrystal(
  Canvas ctx,
  double x,
  double y,
  double s,
  Color accent,
  double t, {
  double hot = 0,
  double rotate = 0,
  String subjectCode = '',
  double bob = 0,
}) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(rotate);
  ctx.scale(s, s);

  final shape = shapeForSubject(subjectCode);
  final pulse = 0.85 + 0.15 * math.sin(t * 2.4 + bob);
  final glowR = (22 + hot * 26) * pulse;

  // Aura
  final auraRect = Rect.fromCircle(center: Offset.zero, radius: glowR);
  final aura = RadialGradient(
    colors: [
      accent.withValues(alpha: 0.55),
      accent.withValues(alpha: 0.20),
      const Color(0x00000000),
    ],
    stops: const [0.0, 0.55, 1.0],
  ).createShader(auraRect);
  ctx.drawCircle(Offset.zero, glowR, Paint()..shader = aura);

  // Body
  final R = 11 + hot * 3;
  final bodyPath = Path();
  switch (shape) {
    case 'hex':
      for (var i = 0; i < 6; i++) {
        final a = (i / 6) * math.pi * 2 - math.pi / 2;
        final px = math.cos(a) * R;
        final py = math.sin(a) * R;
        if (i == 0) {
          bodyPath.moveTo(px, py);
        } else {
          bodyPath.lineTo(px, py);
        }
      }
      break;
    case 'diamond':
      bodyPath.moveTo(0, -R - 1);
      bodyPath.lineTo(R * 0.7, 0);
      bodyPath.lineTo(0, R + 1);
      bodyPath.lineTo(-R * 0.7, 0);
      break;
    case 'octagon':
      for (var i = 0; i < 8; i++) {
        final a = (i / 8) * math.pi * 2 - math.pi / 8;
        final px = math.cos(a) * R;
        final py = math.sin(a) * R;
        if (i == 0) {
          bodyPath.moveTo(px, py);
        } else {
          bodyPath.lineTo(px, py);
        }
      }
      break;
    default: // teardrop
      bodyPath.moveTo(0, -R - 2);
      bodyPath.quadraticBezierTo(R * 0.9, -R * 0.2, R * 0.55, R * 0.6);
      bodyPath.quadraticBezierTo(0, R + 2, -R * 0.55, R * 0.6);
      bodyPath.quadraticBezierTo(-R * 0.9, -R * 0.2, 0, -R - 2);
  }
  bodyPath.close();

  final bodyGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.fromRGBO(
        math.min(255, (accent.r * 255).round() + 80),
        math.min(255, (accent.g * 255).round() + 60),
        math.min(255, (accent.b * 255).round() + 60),
        1.0,
      ),
      accent,
      const Color(0x9E000000),
    ],
    stops: const [0.0, 0.45, 1.0],
  ).createShader(Rect.fromCircle(center: Offset.zero, radius: R));
  ctx.drawPath(bodyPath, Paint()..shader = bodyGrad);

  // Center facet
  ctx.drawLine(
    Offset(0, -R * 0.85),
    Offset(0, R * 0.85),
    Paint()
      ..color = const Color(0xB8FFFFFF)
      ..strokeWidth = 1.0,
  );

  // Rim highlight
  final rim = Path()..moveTo(-R * 0.5, -R * 0.7)
    ..quadraticBezierTo(-R * 0.8, 0, -R * 0.4, R * 0.4);
  ctx.drawPath(
    rim,
    Paint()
      ..color = const Color(0x80FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9,
  );

  // Sparkle
  final sp = 0.6 + 0.4 * math.sin(t * 3.2 + bob);
  final sparkle = Paint()
    ..color = Colors.white.withValues(alpha: sp * (0.7 + hot * 0.3))
    ..strokeWidth = 0.9
    ..strokeCap = StrokeCap.round;
  final sl = R * 0.5;
  ctx.drawLine(Offset(-sl, -R * 0.4), Offset(sl, -R * 0.4), sparkle);
  ctx.drawLine(Offset(0, -R * 0.4 - sl), Offset(0, -R * 0.4 + sl), sparkle);

  ctx.restore();
}

/// Silence unused import warning in some setups.
// ignore: unused_element
final _uiCheck = ui.Gradient.linear(Offset.zero, Offset.zero, const []);
