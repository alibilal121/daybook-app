import 'package:flutter/material.dart';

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

  static const _ink = Color(0xFF18181B);
  static const _slate = Color(0xFF71717A);
  static const _line = Color(0xFFE4E4E7);
  static const _green = Color(0xFF10B981);
  static const _greenBg = Color(0xFFD1FAE5);
  static const _greenFg = Color(0xFF047857);
  static const _rose = Color(0xFFF43F5E);
  static const _roseBg = Color(0xFFFEE2E2);
  static const _roseFg = Color(0xFFBE123C);
  static const _paper = Color(0xFFFAFAFA);

  @override
  Widget build(BuildContext context) {
    final isWide = options.any((o) => o.text.length > 22);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: options.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 1 : 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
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
    final isCorrect = status == true && selected;
    final isWrong = status == false && selected;
    final isPicked = selected && status == null;

    final bg = isCorrect
        ? Challenge._greenBg
        : isWrong
            ? Challenge._roseBg
            : isPicked
                ? Challenge._greenBg
                : Colors.white;
    final border = isCorrect || isPicked
        ? Challenge._green
        : isWrong
            ? Challenge._rose
            : Challenge._line;
    final fg = isCorrect || isPicked
        ? Challenge._greenFg
        : isWrong
            ? Challenge._roseFg
            : Challenge._ink;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: disabled ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border, width: 2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                offset: Offset(0, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: isCorrect
                      ? Challenge._green
                      : isWrong
                          ? Challenge._rose
                          : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isCorrect
                        ? Challenge._green
                        : isWrong
                            ? Challenge._rose
                            : Challenge._line,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  shortcut,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color:
                        isCorrect || isWrong ? Colors.white : Challenge._slate,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
