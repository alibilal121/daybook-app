import 'package:flutter/material.dart';
import '../../../core/audio/sound_service.dart';
import '../../../core/i18n/l10n.dart';
import '../../../models/exercise.dart';
import '../../../theme/app_theme.dart';

class TrueFalseExercise extends StatelessWidget {
  final Exercise exercise;
  final String? selected;
  final bool? lastCorrect;
  final ValueChanged<String> onSelect;

  const TrueFalseExercise({
    super.key,
    required this.exercise,
    required this.selected,
    required this.lastCorrect,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final showFeedback = lastCorrect != null;
    final correctIsTrue = exercise.correctAnswer.toLowerCase() == 'true';

    return Column(
      children: [
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _BigButton(
                label: context.t('auto.true'),
                color: AppColors.green,
                isSelected: selected?.toLowerCase() == 'true',
                isCorrect: correctIsTrue,
                showFeedback: showFeedback,
                onTap: showFeedback
                    ? null
                    : () {
                        sfx('tap');
                        onSelect('true');
                      },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _BigButton(
                label: context.t('auto.false'),
                color: AppColors.rose,
                isSelected: selected?.toLowerCase() == 'false',
                isCorrect: !correctIsTrue,
                showFeedback: showFeedback,
                onTap: showFeedback
                    ? null
                    : () {
                        sfx('tap');
                        onSelect('false');
                      },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BigButton extends StatelessWidget {
  final String label;
  final Color color;
  final bool isSelected;
  final bool isCorrect;
  final bool showFeedback;
  final VoidCallback? onTap;

  const _BigButton({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.isCorrect,
    required this.showFeedback,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color bg = Colors.white;
    Color border = AppColors.neutral200;
    Color text = color;

    if (showFeedback && isCorrect) {
      bg = color;
      border = color;
      text = Colors.white;
    } else if (showFeedback && isSelected && !isCorrect) {
      bg = color.withValues(alpha: 0.15);
      border = color;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: 130,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border(
            top: BorderSide(color: border, width: 3),
            left: BorderSide(color: border, width: 3),
            right: BorderSide(color: border, width: 3),
            bottom: BorderSide(color: border, width: 6),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: text,
            ),
          ),
        ),
      ),
    );
  }
}
