import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────────
///  Daybook design tokens. Every screen pulls from here.
///  Rule: no hardcoded colors, radii, or spacing in screens.
/// ─────────────────────────────────────────────────────────────────

class DbSpace {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x5 = 20.0;
  static const x6 = 24.0;
  static const x8 = 32.0;
  static const x10 = 40.0;
  static const x12 = 48.0;
  static const x16 = 64.0;
}

/// Height reserved at the bottom of every scrollable tab (and any
/// bottom-anchored button, e.g. a FAB) so it clears the floating glass
/// navigation pill instead of sitting behind it.
/// = pill height (64) + top gap (6) + bottom gap (10) + safety margin (4).
const double kBottomNavReserve = 84;

class DbRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 14.0;
  static const xl = 18.0;
  static const xxl = 24.0;
  static const full = 999.0;

  static const rSm = BorderRadius.all(Radius.circular(sm));
  static const rMd = BorderRadius.all(Radius.circular(md));
  static const rLg = BorderRadius.all(Radius.circular(lg));
  static const rXl = BorderRadius.all(Radius.circular(xl));
  static const rXxl = BorderRadius.all(Radius.circular(xxl));
  static const rPill = BorderRadius.all(Radius.circular(full));
}

class DbMotion {
  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 250);

  static const easeOut = Curves.easeOutCubic;
  static const easeIn = Curves.easeInCubic;
  static const std = Curves.easeInOut;
}

class DbShadow {
  static const none = <BoxShadow>[];

  static const soft = [
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];

  static const card = [
    BoxShadow(
      color: Color(0x0D000000),
      blurRadius: 12,
      offset: Offset(0, 2),
    ),
  ];

  static const lifted = [
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 24,
      offset: Offset(0, 6),
    ),
  ];

  static const dark = [
    BoxShadow(
      color: Color(0x40000000),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];
}

class DbColors {
  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color textMuted;
  final Color textFaint;
  final Color primary;
  final Color primaryFg;
  final Color primarySubtle;
  final Color accent;
  final Color accentFg;

  /// Reserved for the "you are here" ribbon indicator. Never buttons
  /// or links. Matches the amber tab in the logo.
  final Color ribbon;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;

  const DbColors({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.primary,
    required this.primaryFg,
    required this.primarySubtle,
    required this.accent,
    required this.accentFg,
    required this.ribbon,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
  });

  static const light = DbColors(
    bg: Color(0xFFF1F4F0),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF4F7F3),
    border: Color(0xFFDDE4DF),
    borderStrong: Color(0xFFC9D3CD),
    text: Color(0xFF10201C),
    textMuted: Color(0xFF5F7069),
    textFaint: Color(0xFF7A8B84),
    primary: Color(0xFF2B6E63),
    primaryFg: Color(0xFFFFFFFF),
    primarySubtle: Color(0xFFDCEBE5),
    accent: Color(0xFFF97316), // streak / XP — was amber
    ribbon: Color(0xFFE8A33D), // "you are here" indicator
    accentFg: Color(0xFFFFFFFF),
    success: Color(0xFF16A34A),
    warning: Color(0xFFF59E0B),
    danger: Color(0xFFE11D48),
    info: Color(0xFF0EA5E9),
  );

  static const dark = DbColors(
    bg: Color(0xFF0C1311),
    surface: Color(0xFF141C19),
    surfaceAlt: Color(0xFF1C2622),
    border: Color(0xFF22302B),
    borderStrong: Color(0xFF2F3F3A),
    text: Color(0xFFE8EFEA),
    textMuted: Color(0xFF91A39B),
    textFaint: Color(0xFF71857D),
    primary: Color(0xFF52C2A8),
    primaryFg: Color(0xFF0F1A1C),
    primarySubtle: Color(0xFF1A302B),
    accent: Color(0xFFFB923C), // streak / XP — dark variant
    ribbon: Color(0xFFE8A33D), // same amber in both themes
    accentFg: Color(0xFF0C1311),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFFF7B7B),
    info: Color(0xFF6DB6EA),
  );

  /// Shared placeholder shades used by both loading-component APIs.
  Color get skeletonBase => identical(this, dark) ? surfaceAlt : border;
  Color get skeletonHighlight =>
      identical(this, dark) ? borderStrong : surfaceAlt;

  static DbColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

class DbType {
  static const _f = 'Rubik';

  static const label = TextStyle(
    fontFamily: _f,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    height: 1.2,
  );
  static const caption = TextStyle(
    fontFamily: _f,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.35,
  );
  static const body = TextStyle(
    fontFamily: _f,
    fontSize: 13.5,
    fontWeight: FontWeight.w500,
    height: 1.45,
  );
  static const bodyLg = TextStyle(
    fontFamily: _f,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.45,
  );
  static const title = TextStyle(
    fontFamily: _f,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.3,
  );
  static const titleLg = TextStyle(
    fontFamily: _f,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    height: 1.25,
  );
  static const heading = TextStyle(
    fontFamily: _f,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    height: 1.2,
  );
  static const display = TextStyle(
    fontFamily: _f,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    height: 1.15,
  );
  static const numeric = TextStyle(
    fontFamily: _f,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const button = TextStyle(
    fontFamily: _f,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
  );
}
