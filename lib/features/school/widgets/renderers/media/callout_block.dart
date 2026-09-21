import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../theme/app_theme.dart';

class CalloutBlock extends StatelessWidget {
  const CalloutBlock({super.key, required this.payload, required this.rtl});
  final Map<String, dynamic> payload;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = (payload['text'] ?? payload['body'] ?? '').toString();
    final title = (payload['title'] ?? '').toString();
    final variant = (payload['variant'] ?? payload['type'] ?? 'info').toString();

    late final Color accent;
    late final IconData icon;
    switch (variant) {
      case 'warning':
        accent = AppColors.amber;
        icon = LucideIcons.alertTriangle;
        break;
      case 'success':
        accent = AppColors.green;
        icon = LucideIcons.checkCircle;
        break;
      case 'error':
        accent = AppColors.rose;
        icon = LucideIcons.alertCircle;
        break;
      default:
        accent = AppColors.sky;
        icon = LucideIcons.info;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(color: accent, width: 4),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title.isNotEmpty) ...[
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: p.ink)),
                  const SizedBox(height: 4),
                ],
                if (text.isNotEmpty)
                  Text(text,
                      style: TextStyle(
                          fontSize: 13.5, height: 1.5, color: p.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
