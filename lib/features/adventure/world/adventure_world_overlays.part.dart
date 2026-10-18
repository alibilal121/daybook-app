part of 'adventure_world_screen.dart';

class _MergedGates {
  const _MergedGates({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.color,
    required this.gates,
    required this.currentGateId,
  });
  final String id;
  final String titleEn;
  final String titleAr;
  final String color;
  final List<WorldGate> gates;
  final String? currentGateId;
}

class _JoystickRing extends StatelessWidget {
  const _JoystickRing({
    required this.knob,
    required this.maxRadius,
    required this.palette,
  });
  final Offset knob;
  final double maxRadius;
  final AdventurePalette palette;

  @override
  Widget build(BuildContext context) {
    final len = knob.distance;
    final capped = len > maxRadius ? maxRadius : len;
    final unit = len > 0 ? knob / len : Offset.zero;
    final knobPos = unit * capped;

    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        children: [
          Center(
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
                border: Border.all(
                  color: palette.goldBright.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
            ),
          ),
          Center(
            child: Transform.translate(
              offset: knobPos,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.goldBright.withValues(alpha: 0.85),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Color? _parseHexColor(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  var h = hex.replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  final n = int.tryParse(h, radix: 16);
  return n == null ? null : Color(n);
}

class _Medallion extends StatelessWidget {
  const _Medallion({
    required this.glyph,
    required this.palette,
    required this.onTap,
    this.badge = 0,
  });
  final String glyph;
  final AdventurePalette palette;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final isDark = palette.isDark;
    final glassA = isDark
        ? const Color.fromRGBO(20, 24, 46, 0.72)
        : const Color.fromRGBO(255, 252, 244, 0.74);
    final glassB = isDark
        ? const Color.fromRGBO(10, 12, 28, 0.54)
        : const Color.fromRGBO(250, 238, 214, 0.56);
    final edge = isDark
        ? const Color.fromRGBO(232, 200, 122, 0.30)
        : const Color.fromRGBO(184, 134, 47, 0.42);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.36, -0.48),
                    radius: 1.0,
                    colors: [glassA, glassB],
                  ),
                  border: Border.all(color: edge, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? const Color.fromRGBO(0, 0, 0, 0.36)
                          : const Color.fromRGBO(110, 72, 28, 0.20),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  glyph,
                  style: const TextStyle(fontSize: 20, height: 1.0),
                ),
              ),
            ),
          ),
        ),
        if (badge > 0)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFD4A843), Color(0xFFB8862F)],
                ),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Color(0xF2FFFAF0),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                badge > 99 ? '99+' : '$badge',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color: palette.ink,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
