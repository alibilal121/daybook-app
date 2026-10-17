import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';

class StreakBadge extends StatelessWidget {
  const StreakBadge({super.key, required this.days, this.small = false});
  final int days;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final fontSize = small ? 12.0 : 14.0;
    return Container(
      padding:
          EdgeInsets.symmetric(horizontal: fontSize, vertical: fontSize / 2),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          EryduArt('flame', size: fontSize + 4, fallback: '🔥'),
          const SizedBox(width: 4),
          Text(
            '$days',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFC54A00),
            ),
          ),
        ],
      ),
    );
  }
}
