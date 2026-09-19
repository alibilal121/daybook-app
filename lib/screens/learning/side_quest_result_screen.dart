import 'package:flutter/material.dart';
import '../../models/side_quest.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import '../../widgets/gamification/confetti.dart';

class SideQuestResultScreen extends StatelessWidget {
  final SideQuestResult? result;
  final SideQuest quest;
  final int correct;
  final int total;

  const SideQuestResultScreen({
    super.key,
    required this.result,
    required this.quest,
    required this.correct,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final r = result;
    final passed = r?.completed ?? false;
    final accuracy = total > 0 ? ((correct / total) * 100).round() : 0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            if (passed)
              const Positioned.fill(child: ConfettiOverlay(pieceCount: 60)),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 40 : 24,
                    vertical: 24,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          Text(
                            passed ? '🏆' : '⚡',
                            style: const TextStyle(fontSize: 80),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            passed ? 'Legendary!' : 'Quest complete',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            quest.title,
                            style: AppText.body(p.slate),
                          ),
                          const SizedBox(height: 28),
                          Row(
                            children: [
                              Expanded(
                                child: _Stat(
                                  label: 'SCORE',
                                  value: '${r?.score ?? 0}',
                                  color: AppColors.amber,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _Stat(
                                  label: 'ACCURACY',
                                  value: '$accuracy%',
                                  color: AppColors.green,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _Stat(
                                  label: 'CORRECT',
                                  value: '$correct / $total',
                                  color: AppColors.sky,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _Stat(
                                  label: 'XP EARNED',
                                  value: '+${r?.xpEarned ?? 0}',
                                  color: AppColors.violet,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 40),
                          DuoButton(
                            label: 'Done',
                            onPressed: () => Navigator.pop(context),
                            variant: DuoButtonVariant.super_,
                            size: DuoButtonSize.lg,
                            fullWidth: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _Stat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: AppColors.neutral500,
            ),
          ),
        ],
      ),
    );
  }
}
