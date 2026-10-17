part of 'today_tab.dart';

class _FriendsActivity extends StatelessWidget {
  const _FriendsActivity({required this.items});
  final List items;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final shown = items.take(3).toList();
    return DaySection(
      title: context.t('home.recentActivity'),
      actionLabel: context.t('home.viewAll'),
      onAction: () => Navigator.pushNamed(context, DayDest.feed.route),
      child: DaySurface(
        child: shown.isEmpty
            ? DayEmpty(
                icon: LucideIcons.sparkles,
                tint: DayTone.purple,
                title: context.t('auto.no_activity_yet'),
                subtitle:
                    context.t('auto.complete_a_lesson_to_appear_in_the_feed'),
              )
            : Column(
                children: [
                  for (var i = 0; i < shown.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: c.border, indent: 68),
                    _FeedRow(
                      item: Map<String, dynamic>.from(shown[i] as Map),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final icon = (item['icon'] ?? '✨').toString();
    final username = (item['username'] ?? '').toString();
    final title = (item['title'] ?? '').toString();
    final subtitle = item['subtitle']?.toString();
    final createdAt = DateTime.tryParse(item['createdAt']?.toString() ?? '');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: EryduBadgeIcon(icon, size: 20, color: c.textMuted),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: DbType.body.copyWith(color: c.text),
                    children: [
                      TextSpan(
                        text: username,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(text: ' '),
                      TextSpan(text: title),
                    ],
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ],
            ),
          ),
          if (createdAt != null) ...[
            const SizedBox(width: 8),
            Text(
              dayTimeAgo(context, createdAt),
              style: DbType.caption.copyWith(color: c.textFaint),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Loading + error ──────────────────────────────────────────────────────

/// Shimmer placeholder shaped exactly like the Today tab.
class _TodayLoading extends StatelessWidget {
  const _TodayLoading({super.key});

  @override
  Widget build(BuildContext context) => const TodaySkeleton();
}

class _TodayError extends StatelessWidget {
  const _TodayError({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DbEmptyState(
      icon: LucideIcons.cloudOff,
      title: context.t('auto.couldnt_load_your_day'),
      body: context.t('auto.check_your_connection_and_try_again'),
      actionLabel: context.t('common.retry'),
      onAction: onRetry,
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────

/// Translation with {placeholders} and an English fallback.
String _tx(BuildContext context, String key, String fallback,
    Map<String, String> params) {
  final v = context.t(key, params);
  if (v != key) return v;
  var out = fallback;
  params.forEach((k, val) => out = out.replaceAll('{$k}', val));
  return out;
}
