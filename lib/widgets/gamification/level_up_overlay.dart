import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/daybook_theme.dart';
import '../../core/i18n/l10n.dart';
import 'confetti.dart';

/// Fullscreen celebration shown when user levels up.
class LevelUpOverlay extends StatefulWidget {
  const LevelUpOverlay({
    super.key,
    required this.levelBefore,
    required this.levelAfter,
    required this.onContinue,
  });
  final int levelBefore;
  final int levelAfter;
  final VoidCallback onContinue;

  @override
  State<LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<LevelUpOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _scale = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut),
    );
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);

    return Stack(
      children: [
        // Dim background
        FadeTransition(
          opacity: _opacity,
          child: Container(color: p.paper.withValues(alpha: 0.94)),
        ),

        // Confetti
        const Positioned.fill(child: ConfettiOverlay(pieceCount: 80)),

        // Content
        Center(
          child: ScaleTransition(
            scale: _scale,
            child: FadeTransition(
              opacity: _opacity,
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🎉', style: TextStyle(fontSize: 80)),
                    const SizedBox(height: 16),
                    Text(
                      context.t('ui.level_up').toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 4,
                        color: DaybookTracks.amber,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.t('ui.level', {'v0': (widget.levelAfter).toString()}),
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -2,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: DaybookTracks.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: DaybookTracks.amber.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.t('ui.lv', {'v0': (widget.levelBefore).toString()}),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: p.slate,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(LucideIcons.arrowRight,
                              color: DaybookTracks.amber, size: 22),
                          const SizedBox(width: 12),
                          Text(
                            context.t('ui.lv', {'v0': (widget.levelAfter).toString()}),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: DaybookTracks.amber,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                    DaybookPrimaryButton(
                      label: context.t('auto.awesome'),
                      onPressed: widget.onContinue,
                      color: DaybookTracks.amber,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
