import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import '../db/db.dart';

/// Option list for multiple-choice / select exercises.
/// Matches React components/lesson/Challenge.jsx.
class ChallengeOption {
  const ChallengeOption({required this.id, required this.text});
  final String id;
  final String text;
}

class Challenge extends StatelessWidget {
  const Challenge({
    super.key,
    required this.options,
    required this.selectedId,
    required this.status, // null | true | false
    required this.onSelect,
    required this.disabled,
  });

  final List<ChallengeOption> options;
  final String? selectedId;
  final bool? status;
  final ValueChanged<String> onSelect;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final isWide = options.any((o) => o.text.length > 22);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: options.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 1 : 2,
        mainAxisSpacing: DbSpace.x2 + 2,
        crossAxisSpacing: DbSpace.x2 + 2,
        mainAxisExtent: 68,
      ),
      itemBuilder: (ctx, i) {
        final o = options[i];
        return _OptionCard(
          text: o.text,
          shortcut: '${i + 1}',
          selected: selectedId == o.id,
          status: status,
          disabled: disabled,
          onTap: () => onSelect(o.id),
        );
      },
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.text,
    required this.shortcut,
    required this.selected,
    required this.status,
    required this.disabled,
    required this.onTap,
  });

  final String text;
  final String shortcut;
  final bool selected;
  final bool? status;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isCorrect = status == true && selected;
    final isWrong = status == false && selected;
    final isPicked = selected && status == null;

    final bg = isCorrect
        ? c.success.withValues(alpha: 0.12)
        : isWrong
            ? c.danger.withValues(alpha: 0.12)
            : isPicked
                ? c.primarySubtle
                : c.surface;
    final border = isCorrect || isPicked
        ? c.success
        : isWrong
            ? c.danger
            : c.border;
    final fg = isCorrect
        ? c.success
        : isWrong
            ? c.danger
            : isPicked
                ? c.primary
                : c.text;

    return DbCard(
      onTap: disabled ? null : onTap,
      borderColor: border,
      padding: const EdgeInsets.symmetric(horizontal: DbSpace.x4, vertical: DbSpace.x3),
      color: bg,
      radius: DbRadius.xl,
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DbType.titleLg.copyWith(color: fg, fontSize: 16),
            ),
          ),
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: isCorrect
                  ? c.success
                  : isWrong
                      ? c.danger
                      : c.surface,
              borderRadius: DbRadius.rSm,
              border: Border.all(
                color: isCorrect
                    ? c.success
                    : isWrong
                        ? c.danger
                        : c.border,
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              shortcut,
              style: DbType.label.copyWith(
                color: isCorrect || isWrong ? Colors.white : c.textMuted,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
