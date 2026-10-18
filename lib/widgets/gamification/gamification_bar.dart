import '../../core/i18n/l10n.dart';
import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/gamification_provider.dart';
import '../../theme/daybook_theme.dart';

/// Compact horizontal bar — hearts · gems · streak · level.
/// Drop this at the top of any screen.
class GamificationBar extends StatelessWidget {
  const GamificationBar({
    super.key,
    this.onHeartsTap,
    this.onGemsTap,
    this.onStreakTap,
    this.onLevelTap,
  });
  final VoidCallback? onHeartsTap;
  final VoidCallback? onGemsTap;
  final VoidCallback? onStreakTap;
  final VoidCallback? onLevelTap;

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);

    return Consumer<GamificationProvider>(
      builder: (context, gp, _) {
        final s = gp.summary;
        if (s == null) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              _Chip(
                icon: 'heart',
                value: '${s.hearts}/${s.maxHearts}',
                color: p.danger,
                palette: p,
                onTap: onHeartsTap,
              ),
              const SizedBox(width: 8),
              _Chip(
                icon: 'gem',
                value: '${s.gems}',
                color: DaybookTracks.health,
                palette: p,
                onTap: onGemsTap,
              ),
              const SizedBox(width: 8),
              _Chip(
                icon: 'flame',
                value: '${s.streak}',
                color: DaybookTracks.amber,
                palette: p,
                onTap: onStreakTap,
              ),
              const Spacer(),
              _LevelChip(summary: s, palette: p, onTap: onLevelTap),
            ],
          ),
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.value,
    required this.color,
    required this.palette,
    this.onTap,
  });
  final String icon;
  final String value;
  final Color color;
  final DaybookPalette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              EryduArt(icon, size: 21, fallback: '✨'),
              const SizedBox(width: 5),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.summary,
    required this.palette,
    this.onTap,
  });
  final dynamic summary;
  final DaybookPalette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: DaybookTracks.learn.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const EryduArt('star', size: 19, fallback: '⭐'),
              const SizedBox(width: 5),
              Text(
                context.t('ui.lv', {'v0': (summary.level).toString()}),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                  color: DaybookTracks.learn,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 40,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: summary.levelProgress as double,
                    minHeight: 4,
                    backgroundColor:
                        DaybookTracks.learn.withValues(alpha: 0.15),
                    valueColor: const AlwaysStoppedAnimation(
                      DaybookTracks.learn,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
