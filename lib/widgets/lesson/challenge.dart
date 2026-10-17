import 'package:flutter/material.dart';
import '../../core/config/learning_media_catalog.dart';
import '../media/learning_media_artwork.dart';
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
    this.onPronounce,
  });

  final List<ChallengeOption> options;
  final String? selectedId;
  final bool? status;
  final ValueChanged<String> onSelect;
  final bool disabled;
  final bool illustrate;
  final ValueChanged<int>? onPronounce;

  @override
  Widget build(BuildContext context) {
    if (!illustrate) return _buildChoices(null);
    return FutureBuilder<LearningMediaCatalog>(
      future: LearningMediaCatalog.get(),
      builder: (context, snapshot) => _buildChoices(snapshot.data),
    );
  }

  Widget _buildChoices(LearningMediaCatalog? media) {
    final isWide = options.any((o) => o.text.length > 22);
    final pictures = options.map((o) => media?.optionImageUrl(o.text)).toList();
    final showPictures = illustrate && pictures.every((s) => s != null);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: options.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 1 : 2,
        mainAxisSpacing: DbSpace.x2 + 2,
        crossAxisSpacing: DbSpace.x2 + 2,
        mainAxisExtent: showPictures ? 106 : 68,
      ),
      itemBuilder: (ctx, i) {
        final o = options[i];
        return _OptionCard(
          picture: showPictures ? pictures[i] : null,
          text: o.text,
          shortcut: '${i + 1}',
          selected: selectedId == o.id,
          status: status,
          disabled: disabled,
          onTap: () {
            onSelect(o.id);
            onPronounce?.call(i);
          },
        );
      },
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.text,
    required this.picture,
    required this.shortcut,
    required this.selected,
    required this.status,
    required this.disabled,
    required this.onTap,
  });

  final String text;
  final String? picture;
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
      padding: const EdgeInsets.symmetric(
          horizontal: DbSpace.x4, vertical: DbSpace.x3),
      color: bg,
      radius: DbRadius.xl,
      child: Row(
        children: [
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
          const SizedBox(width: 12),
          if (picture != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LearningMediaPicture(
                url: picture!,
                width: 64,
                height: 64,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              text,
              textAlign: TextAlign.start,
              textDirection: RegExp(r'[\u0590-\u08FF]').hasMatch(text)
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DbType.titleLg.copyWith(color: fg, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
