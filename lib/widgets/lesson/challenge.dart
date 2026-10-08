import 'package:flutter/material.dart';
import '../../core/lesson/option_visuals.dart';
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
    this.illustrate = false,
  });

  /// Show a picture on each choice (English A1 lessons), only when every choice has one.
  final bool illustrate;
  final List<ChallengeOption> options;
  final String? selectedId;
  final bool? status;
  final ValueChanged<String> onSelect;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final isWide = options.any((o) => o.text.length > 22);
    final ids = options.map((o) => optionVisualId(o.text)).toList();
    // Give every choice equal visual support; never illustrate only the answer.
    final showPictures = illustrate && ids.isNotEmpty && ids.every((id) => id != null);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: options.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 1 : 2,
        mainAxisSpacing: DbSpace.x2 + 2,
        crossAxisSpacing: DbSpace.x2 + 2,
        mainAxisExtent: showPictures ? 96 : 68,
      ),
      itemBuilder: (ctx, i) {
        final o = options[i];
        return _OptionCard(
          text: o.text,
          pictureUrl: showPictures ? optionVisualUrl(ids[i]!) : null,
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
    this.pictureUrl,
    required this.shortcut,
    required this.selected,
    required this.status,
    required this.disabled,
    required this.onTap,
  });

  final String text;
  final String? pictureUrl;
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
          if (pictureUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                pictureUrl!,
                width: 84,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox(width: 84, height: 64),
              ),
            ),
            const SizedBox(width: DbSpace.x3),
          ],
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
