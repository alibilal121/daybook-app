import 'package:flutter/material.dart';
import '../../theme/tokens.dart';
import 'feedback_sticker.dart';

/// Owl + speech bubble — matches React components/lesson/QuestionBubble.jsx.
class QuestionBubble extends StatelessWidget {
  const QuestionBubble({super.key, required this.question});
  final String question;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const FeedbackSticker(size: 64),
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
