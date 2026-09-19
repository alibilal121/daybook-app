import 'package:flutter/material.dart';

class HeartsDisplay extends StatelessWidget {
  const HeartsDisplay({
    super.key,
    required this.hearts,
    this.maxHearts = 5,
    this.size = 18,
  });
  final int hearts;
  final int maxHearts;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxHearts, (i) {
        final filled = i < hearts;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: Icon(
            filled ? Icons.favorite : Icons.favorite_border,
            color: filled ? Colors.red : Colors.grey[400],
            size: size,
          ),
        );
      }),
    );
  }
}
