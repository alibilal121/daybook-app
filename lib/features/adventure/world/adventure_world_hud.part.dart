part of 'adventure_world_screen.dart';

class _HudPanel extends StatelessWidget {
  const _HudPanel({
    required this.palette,
    required this.isAr,
    required this.xp,
    required this.gems,
    required this.steps,
    required this.stepsMax,
    required this.atlasUnlocked,
    required this.atlasTotal,
    required this.hearts,
    required this.heartsMax,
    required this.onClose,
  });

  final AdventurePalette palette;
  final bool isAr;
  final int xp;
  final int gems;
  final int steps;
  final int stepsMax;
  final int atlasUnlocked;
  final int atlasTotal;
  final int hearts;
  final int heartsMax;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final pct = atlasTotal == 0 ? 0.0 : atlasUnlocked / atlasTotal;
    final isDark = palette.isDark;
    final glassColor = isDark
        ? const Color.fromRGBO(9, 11, 26, 0.60)
        : const Color.fromRGBO(255, 251, 243, 0.66);
    final edge = isDark
        ? const Color.fromRGBO(232, 200, 122, 0.24)
        : const Color.fromRGBO(184, 134, 47, 0.34);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            decoration: BoxDecoration(
              color: glassColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: edge),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? const Color.fromRGBO(0, 0, 0, 0.45)
                      : const Color.fromRGBO(110, 72, 28, 0.22),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: onClose,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            LucideIcons.x,
                            size: 16,
                            color: palette.gold.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      _HudStat(
                        label: context.t('adventure.hearts'),
                        value: '$hearts/$heartsMax',
                        palette: palette,
                      ),
                      _Rune(palette: palette),
                      _HudStat(
                        label: context.t('adv.atlas'),
                        value: '$atlasUnlocked/$atlasTotal',
                        palette: palette,
                      ),
                      _Rune(palette: palette),
                      _HudStat(
                        label: context.t('adv.steps'),
                        value: '$steps/$stepsMax',
                        palette: palette,
                      ),
                      _Rune(palette: palette),
                      _HudStat(
                        label: context.t('adv.gems'),
                        value: '$gems',
                        palette: palette,
                      ),
                      _Rune(palette: palette),
                      _HudStat(
                        label: context.t('adv.xp'),
                        value: '$xp',
                        palette: palette,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 200,
                    height: 2,
                    child: Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: const Color.fromRGBO(184, 134, 47, 0.18),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: pct.clamp(0.0, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color.fromRGBO(232, 200, 122, 0.45),
                                  palette.goldBright,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HudStat extends StatelessWidget {
  const _HudStat({
    required this.label,
    required this.value,
    required this.palette,
  });
  final String label;
  final String value;
  final AdventurePalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 8.5,
              letterSpacing: 0.3,
              color: palette.gold.withValues(alpha: 0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.05,
              color: palette.parchment,
            ),
          ),
        ],
      ),
    );
  }
}

class _Rune extends StatelessWidget {
  const _Rune({required this.palette});
  final AdventurePalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Icon(
        LucideIcons.chevronRight,
        size: 10,
        color: palette.gold.withValues(alpha: 0.4),
      ),
    );
  }
}
