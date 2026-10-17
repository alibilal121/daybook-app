import 'package:flutter/material.dart';
import '../../core/i18n/l10n.dart';
import '../../theme/tokens.dart';
import 'erydu_feedback_owl.dart';

/// Code-drawn Erydu owl + speech bubble for lesson questions.
class QuestionBubble extends StatelessWidget {
  const QuestionBubble({super.key, required this.question, this.status});
  final String question;
  final bool? status;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          EryduFeedbackOwl(
            isCorrect: status,
            size: DbSpace.x16 + DbSpace.x4,
            correctColor: c.success,
            incorrectColor: c.danger,
            correctLabel: context.t('auto.nicely_done'),
            incorrectLabel: context.t('auto.not_quite_try_again'),
          ),
          const SizedBox(width: DbSpace.x2),
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DbSpace.x5,
                    vertical: DbSpace.x4,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: DbRadius.rXl,
                    border: Border.all(color: c.border, width: 2),
                  ),
                  child: Text(
                    question,
                    style: DbType.titleLg.copyWith(
                      color: c.text,
                      fontSize: 17,
                      height: 1.35,
                    ),
                  ),
                ),
                // Tail (rotated square poking out left)
                Positioned(
                  left: -8,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Transform.rotate(
                      angle: 0.785398, // 45°
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: c.surface,
                          border: Border(
                            left: BorderSide(color: c.border, width: 2),
                            bottom: BorderSide(color: c.border, width: 2),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
