import 'package:flutter/material.dart';
import '../../../core/audio/sound_service.dart';
import '../../../core/i18n/l10n.dart';
import '../../../models/exercise.dart';
import '../../../theme/app_theme.dart';

class WordOrderExercise extends StatefulWidget {
  final Exercise exercise;
  final ValueChanged<String> onSelect;

  const WordOrderExercise({
    super.key,
    required this.exercise,
    required this.onSelect,
  });

  @override
  State<WordOrderExercise> createState() => _WordOrderExerciseState();
}

class _WordOrderExerciseState extends State<WordOrderExercise> {
  late List<String> _pool;
  final List<String> _chosen = [];

  @override
  void initState() {
    super.initState();
    final correct = widget.exercise.correctAnswer;
    _pool = correct.split(' ')..shuffle();
  }

  void _pick(String word) {
    sfx('tap');
    setState(() {
      _pool.remove(word);
      _chosen.add(word);
      widget.onSelect(_chosen.join(' '));
    });
  }

  void _return(String word) {
    sfx('tap');
    setState(() {
      _chosen.remove(word);
      _pool.add(word);
      widget.onSelect(_chosen.join(' '));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sentence builder area
        Container(
          constraints: const BoxConstraints(minHeight: 110),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.neutral200, width: 2),
          ),
          child: _chosen.isEmpty
              ? Center(
                  child: Text(
                    context.t('auto.tap_words_below_to_build_the_sentence'),
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.neutral400,
                    ),
                  ),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _chosen
                      .map((w) => _WordChip(
                            label: w,
                            onTap: () => _return(w),
                            color: AppColors.sky,
                          ))
                      .toList(),
                ),
        ),
        const SizedBox(height: 24),

        Text(context.t('ui.available_words').toUpperCase(), style: AppText.dateLine(AppColors.neutral500)),
        const SizedBox(height: 10),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _pool
              .map((w) => _WordChip(
                    label: w,
                    onTap: () => _pick(w),
                    color: AppColors.neutral400,
                  ))
              .toList(),
        ),
      ],
    );
  }
}

class _WordChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _WordChip({
    required this.label,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border(
            top: BorderSide(color: color, width: 2),
            left: BorderSide(color: color, width: 2),
            right: BorderSide(color: color, width: 2),
            bottom: BorderSide(color: color, width: 4),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.neutral700,
          ),
        ),
      ),
    );
  }
}
