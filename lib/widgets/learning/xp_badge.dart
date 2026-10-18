import '../../core/i18n/l10n.dart';
import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';

class XPBadge extends StatelessWidget {
  const XPBadge({super.key, required this.xp, this.small = false});
  final int xp;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final fontSize = small ? 12.0 : 14.0;
    final padding = small ? 6.0 : 8.0;
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: padding * 1.5, vertical: padding / 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFDCB6E).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          EryduArt('star', size: fontSize + 4, fallback: '⭐'),
          const SizedBox(width: 4),
          Text(
            context.t('ui.xp_c8e5f6', {'v0': (xp).toString()}),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFB87B00),
            ),
          ),
        ],
      ),
    );
  }
}
