import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/pro_provider.dart';
import 'pro_texts.dart';

/// The "GO PRO" card used in the side menu: gradient tile, round premium badge,
/// title + subtitle and a GO PRO pill. [compact] shows only the round badge
/// (collapsed desktop sidebar).
class ProUpgradeCard extends StatelessWidget {
  const ProUpgradeCard({super.key, required this.onTap, this.compact = false});
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    final tx = ProTexts.of(context);
    final isPro = context.select<ProProvider, bool>((p) => p.isPro);

    final badge = Container(
      width: compact ? 40 : 48,
      height: compact ? 40 : 48,
      decoration: BoxDecoration(
        color: cs.primary,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: cs.primary.withValues(alpha: .3), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Icon(isPro ? LucideIcons.badgeCheck : LucideIcons.award, color: Colors.white, size: compact ? 22 : 26),
    );

    if (compact) {
      return Tooltip(
        message: tx.title,
        child: InkWell(onTap: onTap, customBorder: const CircleBorder(), child: Center(child: badge)),
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [cs.primary.withValues(alpha: .2), cs.primaryContainer.withValues(alpha: .4)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: cs.primary.withValues(alpha: .2)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              badge,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tx.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: cs.onSurface)),
                    const SizedBox(height: 2),
                    Text(isPro ? tx.youArePro : tx.unlockMore,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.textTheme.bodySmall?.copyWith(color: cs.onSurface.withValues(alpha: .7), fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              if (!isPro) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(100)),
                  child: Text(tx.goPro,
                      style: t.textTheme.labelMedium?.copyWith(color: cs.onPrimary, fontWeight: FontWeight.w800)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
