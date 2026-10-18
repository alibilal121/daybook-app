import 'package:flutter/material.dart';
import '../../theme/tokens.dart';
import '../../core/i18n/l10n.dart';

/// Tap-to-build word bank — matches React components/lesson/WordBank.jsx.
class WordBank extends StatelessWidget {
  const WordBank({
    super.key,
    required this.options,
    required this.answer, // indices into [options]
    required this.onChange,
    required this.status, // null | true | false
    required this.disabled,
  });

  final List<String> options;
  final List<int> answer;
  final ValueChanged<List<int>> onChange;
  final bool? status;
  final bool disabled;

  void _addChip(int idx) {
    if (disabled || answer.contains(idx)) return;
    onChange([...answer, idx]);
  }

  void _removeChip(int pos) {
    if (disabled) return;
    final next = [...answer]..removeAt(pos);
    onChange(next);
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    // Zone styling
    final zoneBg = status == true
        ? c.success.withValues(alpha: 0.08)
        : status == false
            ? c.danger.withValues(alpha: 0.08)
            : c.surfaceAlt;
    final zoneBorder = status == true
        ? c.success
        : status == false
            ? c.danger
            : c.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Answer zone
        Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(DbSpace.x3),
          decoration: BoxDecoration(
            color: zoneBg,
            borderRadius: DbRadius.rXl,
            border: Border.all(color: zoneBorder, width: 2),
          ),
          child: Wrap(
            spacing: DbSpace.x2,
            runSpacing: DbSpace.x2,
            children: answer.isEmpty
                ? [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DbSpace.x2,
                        vertical: DbSpace.x3,
                      ),
                      child: Text(
                        context.t('auto.tap_words_below_to_build_the_sentence'),
                        style: DbType.caption.copyWith(
                          color: c.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ]
                : answer.asMap().entries.map((e) {
                    final pos = e.key;
                    final idx = e.value;
                    return _Chip(
                      label: options[idx],
                      onTap: () => _removeChip(pos),
                      disabled: disabled,
                      borderColor: zoneBorder,
                    );
                  }).toList(),
          ),
        ),
        const SizedBox(height: DbSpace.x3 + 2),

        // Divider label
        Center(
          child: Text(context.t('lesson.wordBank').toUpperCase(), style: DbType.label.copyWith(color: c.textMuted)),
        ),
        const SizedBox(height: DbSpace.x2 + 2),

        // Chips zone
        Wrap(
          alignment: WrapAlignment.center,
          spacing: DbSpace.x2,
          runSpacing: DbSpace.x2,
          children: options.asMap().entries.map((e) {
            final idx = e.key;
            final used = answer.contains(idx);
            return _Chip(
              label: e.value,
              onTap: used || disabled ? null : () => _addChip(idx),
              disabled: used || disabled,
              used: used,
              borderColor: c.border,
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.onTap,
    required this.disabled,
    required this.borderColor,
    this.used = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool disabled;
  final Color borderColor;
  final bool used;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Material(
      color: used ? c.surfaceAlt : c.surface,
      borderRadius: DbRadius.rMd,
      child: InkWell(
        borderRadius: DbRadius.rMd,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: DbSpace.x3 + 2, vertical: DbSpace.x2 + 2),
          decoration: BoxDecoration(
            borderRadius: DbRadius.rMd,
            border: Border.all(
              color: used ? c.surfaceAlt : borderColor,
              width: 2,
            ),
          ),
          child: Text(
            label,
            style: DbType.titleLg.copyWith(
              color: used ? c.textFaint : c.text,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }
}
