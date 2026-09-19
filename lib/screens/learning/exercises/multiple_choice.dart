import 'package:flutter/material.dart';
import '../../../core/audio/sound_service.dart';
import '../../../models/exercise.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/media/duo_image.dart';

class MultipleChoiceExercise extends StatelessWidget {
  final Exercise exercise;
  final String? selected;
  final bool? lastCorrect;
  final ValueChanged<String> onSelect;

  const MultipleChoiceExercise({
    super.key,
    required this.exercise,
    required this.selected,
    required this.lastCorrect,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final options = exercise.options ?? [];
    if (options.isEmpty) return const SizedBox.shrink();

    final showFeedback = lastCorrect != null;
    final showImageGrid = exercise.imageUrl == null &&
        options.any((o) => o.length <= 4); // heuristic: images are short/emojis

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Optional question image
        if (exercise.imageUrl != null && exercise.imageUrl!.isNotEmpty) ...[
          Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.neutral200, width: 2),
              ),
              child: DuoImage(
                src: exercise.imageUrl,
                width: 240,
                height: 240,
                fit: BoxFit.contain,
                radius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],

        // Options grid (2 columns)
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: options.any((o) => o.length > 6) ? 2.2 : 1.4,
          children: options.map((opt) {
            final isSelected = selected == opt;
            final isCorrect = opt == exercise.correctAnswer;

            Color bg = Colors.white;
            Color border = AppColors.neutral200;

            if (showFeedback && isCorrect) {
              bg = AppColors.green.withValues(alpha: 0.1);
              border = AppColors.green;
            } else if (showFeedback && isSelected && !isCorrect) {
              bg = AppColors.rose.withValues(alpha: 0.1);
              border = AppColors.rose;
            } else if (isSelected) {
              bg = AppColors.skyLight;
              border = AppColors.sky;
            }

            return GestureDetector(
              onTap: showFeedback
                  ? null
                  : () {
                      sfx('tap');
                      onSelect(opt);
                    },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border(
                    top: BorderSide(color: border, width: 2),
                    left: BorderSide(color: border, width: 2),
                    right: BorderSide(color: border, width: 2),
                    bottom: BorderSide(color: border, width: 4),
                  ),
                ),
                child: Center(
                  child: Text(
                    opt,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.neutral700,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
