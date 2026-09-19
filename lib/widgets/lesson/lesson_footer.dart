import 'package:flutter/material.dart';

/// Fixed bottom bar — matches React components/lesson/LessonFooter.jsx.
///
/// Button label switches based on [status]:
///   null         →  "Check"
///   true         →  "Continue"
///   false        →  "Got it"
///   completed    →  "Finish"
class LessonFooter extends StatelessWidget {
  const LessonFooter({
    super.key,
    required this.onCheck,
    required this.status,
    required this.disabled,
    this.completed = false,
    this.isLast = false,
  });

  final VoidCallback onCheck;
  final bool? status; // null=idle, true=correct, false=wrong
  final bool disabled;
  final bool completed;
  final bool isLast;

  static const _ink = Color(0xFF18181B);
  static const _line = Color(0xFFE4E4E7);
  static const _green = Color(0xFF059669);
  static const _greenDark = Color(0xFF047857);
  static const _rose = Color(0xFFE11D48);
  static const _roseDark = Color(0xFF9F1239);
  static const _greenBg = Color(0xFFECFDF5);
  static const _greenBorder = Color(0xFFA7F3D0);
  static const _roseBg = Color(0xFFFEF2F2);
  static const _roseBorder = Color(0xFFFECDD3);

  @override
  Widget build(BuildContext context) {
    final isCorrect = status == true;
    final isWrong = status == false;

    final bgColor = isCorrect
        ? _greenBg
        : isWrong
            ? _roseBg
            : Colors.white;
    final borderColor = isCorrect
        ? _greenBorder
        : isWrong
            ? _roseBorder
            : _line;

    final label = completed
        ? (isLast ? 'Finish' : 'Continue')
        : isCorrect
            ? 'Continue'
            : isWrong
                ? 'Got it'
                : 'Check';

    final btnColor = isWrong ? _rose : _green;
    final btnShadow = isWrong ? _roseDark : _greenDark;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(top: BorderSide(color: borderColor, width: 2)),
      ),
      padding: EdgeInsets.only(
        top: 14,
        bottom: 14 + MediaQuery.of(context).padding.bottom,
        left: 16,
        right: 16,
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 640;
          final feedback = _feedback(isCorrect, isWrong);
          final button = _button(label, btnColor, btnShadow);

          if (wide) {
            return Row(
              children: [
                Expanded(child: feedback),
                const SizedBox(width: 20),
                button,
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (feedback != const SizedBox.shrink()) ...[
                feedback,
                const SizedBox(height: 12),
              ],
              button,
            ],
          );
        }),
      ),
    );
  }

  Widget _feedback(bool isCorrect, bool isWrong) {
    if (!isCorrect && !isWrong) return const SizedBox.shrink();
    return SizedBox(
      height: 32,
      child: Row(
        children: [
          Icon(
            isCorrect ? Icons.check_circle : Icons.cancel,
            size: 26,
            color: isCorrect ? _green : _rose,
          ),
          const SizedBox(width: 8),
          Text(
            isCorrect ? 'Nicely done!' : 'Not quite — try again',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isCorrect ? _greenDark : _roseDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(String label, Color color, Color shadow) {
    return SizedBox(
      width: 200,
      height: 52,
      child: Material(
        color: disabled ? color.withValues(alpha: 0.4) : color,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: disabled ? null : onCheck,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: disabled
                  ? null
                  : [
                      BoxShadow(
                        color: shadow,
                        offset: const Offset(0, 4),
                        blurRadius: 0,
                      ),
                    ],
            ),
            child: Text(
              label.toUpperCase(),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
