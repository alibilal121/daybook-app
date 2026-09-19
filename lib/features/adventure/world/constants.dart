import 'dart:ui';

/// Ported from `src/pages/adventure/engine/constants.js`.
/// Sky palette, physics tuning, world geometry.
class AdventurePhysics {
  static const double driftAccel = 320;
  static const double driftDamp  = 1.8;
  static const double maxSpeed   = 260;
  static const double reach      = 190;
}

class AdventureWorldGeom {
  static const double spacing   = 780;   // distance between books
  static const double baseWidth = 2400;
  static const double pad       = 1200;
}

class AdventurePalette {
  final Color sky0;      // top
  final Color sky1;
  final Color sky2;
  final Color sky3;      // horizon
  final Color gold;
  final Color goldBright;
  final Color goldDeep;
  final Color parchment;
  final Color ink;
  final bool isDark;

  const AdventurePalette({
    required this.sky0,
    required this.sky1,
    required this.sky2,
    required this.sky3,
    required this.gold,
    required this.goldBright,
    required this.goldDeep,
    required this.parchment,
    required this.ink,
    required this.isDark,
  });

  static const light = AdventurePalette(
    sky0: Color(0xFF8FB8D8),
    sky1: Color(0xFFC8D8E0),
    sky2: Color(0xFFEEDCBB),
    sky3: Color(0xFFE8B678),
    gold: Color(0xFFB8862F),
    goldBright: Color(0xFFD4A843),
    goldDeep: Color(0xFF7A5518),
    parchment: Color(0xFF241A0E),
    ink: Color(0xFFFFFFFF),
    isDark: false,
  );

  static const dark = AdventurePalette(
    sky0: Color(0xFF060B22),
    sky1: Color(0xFF101736),
    sky2: Color(0xFF1B1A42),
    sky3: Color(0xFF2A1B3E),
    gold: Color(0xFFE8C87A),
    goldBright: Color(0xFFF7E3B0),
    goldDeep: Color(0xFFF7E3B0),
    parchment: Color(0xFFF2E8D2),
    ink: Color(0xFF0A0818),
    isDark: true,
  );
}
