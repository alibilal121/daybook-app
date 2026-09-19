import 'package:flutter/material.dart';

/// Owl + speech bubble — matches React components/lesson/QuestionBubble.jsx.
class QuestionBubble extends StatelessWidget {
  const QuestionBubble({super.key, required this.question});
  final String question;

  static const _ink = Color(0xFF18181B);
  static const _line = Color(0xFFE4E4E7);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text('🦉', style: TextStyle(fontSize: 46)),
          const SizedBox(width: 8),
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _line, width: 2),
                  ),
                  child: Text(
                    question,
                    style: const TextStyle(
                      fontSize: 17,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: _ink,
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
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            left: BorderSide(color: _line, width: 2),
                            bottom: BorderSide(color: _line, width: 2),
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
