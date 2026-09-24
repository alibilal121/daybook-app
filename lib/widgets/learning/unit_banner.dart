import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/i18n/l10n.dart';
import '../../theme/duolingo_theme.dart';

/// Green unit banner — matches React's UnitBanner.
class UnitBanner extends StatelessWidget {
  const UnitBanner({
    super.key,
    required this.title,
    required this.description,
    this.onContinue,
  });
  final String title;
  final String description;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: DuoPalette.green,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 15.5,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          if (onContinue != null) ...[
            const SizedBox(width: 12),
            DuoButton(
              label: context.t('common.continue'),
              icon: LucideIcons.bookOpen,
              onPressed: onContinue,
              variant: DuoButtonVariant.secondaryOutline,
            ),
          ],
        ],
      ),
    );
  }
}
