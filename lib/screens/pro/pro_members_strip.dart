import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../providers/pro_provider.dart';
import 'pro_texts.dart';

/// Horizontal row of Pro members who chose to be shown (avatar + name + badge).
class ProMembersStrip extends StatelessWidget {
  const ProMembersStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final tx = ProTexts.of(context);
    final members = context.watch<ProProvider>().members;
    if (members.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Center(child: Text(tx.noMembers, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant))),
      );
    }
    return SizedBox(
      height: 104,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: members.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final m = members[i];
          final name = (m['name'] ?? '').toString();
          final url = AppConfig.resolveAssetUrl(m['avatar']?.toString()) ?? '';
          return SizedBox(
            width: 76,
            child: Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
                      child: url.isEmpty ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?') : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: t.colorScheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: t.colorScheme.surface, width: 2),
                        ),
                        child: const Icon(LucideIcons.badgeCheck, size: 12, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(name.length > 10 ? '${name.substring(0, 8)}...' : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: t.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          );
        },
      ),
    );
  }
}
