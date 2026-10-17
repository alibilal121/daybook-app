import 'package:flutter/material.dart';
import '../../core/i18n/l10n.dart';
import '../db/db.dart';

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
    this.correctAnswer,
  });

  final VoidCallback onCheck;
  final bool? status; // null=idle, true=correct, false=wrong
  final bool disabled;
  final bool completed;
  final bool isLast;
  final String? correctAnswer;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isCorrect = status == true;
    final isWrong = status == false;

    final bgColor = isCorrect
        ? c.success.withValues(alpha: 0.08)
        : isWrong
            ? c.danger.withValues(alpha: 0.08)
            : c.surface;
    final borderColor = isCorrect
        ? c.success.withValues(alpha: 0.4)
        : isWrong
            ? c.danger.withValues(alpha: 0.4)
            : c.border;

    final label = completed
        ? (isLast ? context.t('learn.finish') : context.t('common.continue'))
        : isCorrect
            ? context.t('common.continue')
            : isWrong
                ? context.t('auto.got_it')
                : context.t('lesson.check');

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(top: BorderSide(color: borderColor, width: 2)),
      ),
      padding: EdgeInsets.only(
        top: DbSpace.x3 + 2,
        bottom: DbSpace.x3 + 2 + MediaQuery.of(context).padding.bottom,
        left: DbSpace.x4,
        right: DbSpace.x4,
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 640;
          final feedback = _feedback(context, c, isCorrect, isWrong);
          final button = _button(c, label, isWrong);

          if (wide) {
            return Row(
              children: [
                Expanded(child: feedback),
                const SizedBox(width: DbSpace.x5),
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
                const SizedBox(height: DbSpace.x3),
              ],
              button,
            ],
          );
        }),
      ),
    );
  }

  Widget _feedback(
      BuildContext context, DbColors c, bool isCorrect, bool isWrong) {
    if (!isCorrect && !isWrong) return const SizedBox.shrink();
    final tint = isCorrect ? c.success : c.danger;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isWrong) ...[
          Text(context.t('lesson.correctAnswer'),
              style: DbType.label.copyWith(color: tint)),
          const SizedBox(height: DbSpace.x1),
        ],
        Text(isCorrect ? context.t('auto.nicely_done') : (correctAnswer ?? ''),
            style: DbType.title.copyWith(color: tint, fontSize: 15)),
      ],
    );
  }

  Widget _button(DbColors c, String label, bool isWrong) {
    return SizedBox(
      width: 200,
      child: DbButton(
        label: label.toUpperCase(),
        variant: isWrong ? DbButtonVariant.danger : DbButtonVariant.primary,
        size: DbButtonSize.lg,
        expand: true,
        onPressed: disabled ? null : onCheck,
      ),
    );
  }
}
