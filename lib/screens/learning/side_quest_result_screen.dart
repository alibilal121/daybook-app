import 'package:flutter/material.dart';
import '../../core/i18n/l10n.dart';
import '../../models/side_quest.dart';
import '../../widgets/gamification/confetti.dart';
import 'package:daybook_app/widgets/db/db.dart';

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
    final c = DbColors.of(context);
    final r = result;
    final passed = r?.completed ?? false;
    final accuracy = total > 0 ? ((correct / total) * 100).round() : 0;

    return Scaffold(
      backgroundColor: c.bg,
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
                    horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                    vertical: DbSpace.x5,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        children: [
                          const SizedBox(height: DbSpace.x5),
                          Text(
                            passed ? '🏆' : '⚡',
                            style: const TextStyle(fontSize: 80),
                          ),
                          const SizedBox(height: DbSpace.x4),
                          Text(
                            passed ? context.t('auto.legendary') : context.t('auto.quest_complete'),
                            style: DbType.display.copyWith(color: c.text, fontSize: 32),
                          ),
                          const SizedBox(height: DbSpace.x1 + 2),
                          Text(
                            quest.title,
                            style: DbType.body.copyWith(color: c.textMuted),
                          ),
                          const SizedBox(height: DbSpace.x8),
                          Row(
                            children: [
                              Expanded(
                                child: _Stat(
                                  label: context.t('game.score').toUpperCase(),
                                  value: '${r?.score ?? 0}',
                                  color: c.warning,
                                ),
                              ),
                              const SizedBox(width: DbSpace.x3),
                              Expanded(
                                child: _Stat(
                                  label: context.t('lesson.accuracy').toUpperCase(),
                                  value: '$accuracy%',
                                  color: c.success,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: DbSpace.x3),
                          Row(
                            children: [
                              Expanded(
                                child: _Stat(
                                  label: context.t('review.correct').toUpperCase(),
                                  value: '$correct / $total',
                                  color: c.info,
                                ),
                              ),
                              const SizedBox(width: DbSpace.x3),
                              Expanded(
                                child: _Stat(
                                  label: context.t('game.xpEarned').toUpperCase(),
                                  value: '+${r?.xpEarned ?? 0}',
                                  color: c.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: DbSpace.x10),
                          DbButton(
                            label: context.t('common.done'),
                            onPressed: () => Navigator.pop(context),
                            variant: DbButtonVariant.primary,
                            size: DbButtonSize.lg,
                            expand: true,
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
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x5, horizontal: DbSpace.x3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: DbRadius.rXl,
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: DbType.titleLg.copyWith(color: color, fontSize: 22),
          ),
          const SizedBox(height: DbSpace.x1),
          Text(label, style: DbType.label.copyWith(color: c.textMuted)),
        ],
      ),
    );
  }
}
