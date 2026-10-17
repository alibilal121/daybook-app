import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import '../../widgets/db/db.dart';

/// Social landing page — mirrors the React SocialHome.jsx structure.
/// Groups together: friends, requests, feed, compare, add friend.
class SocialHomeScreen extends StatefulWidget {
  const SocialHomeScreen({super.key});
  @override
  State<SocialHomeScreen> createState() => _SocialHomeScreenState();
}

class _SocialHomeScreenState extends State<SocialHomeScreen> {
  bool _loading = true;
  int _friendsCount = 0;
  int _requestsCount = 0;
  List<Map<String, dynamic>> _friends = [];
  List<Map<String, dynamic>> _requests = [];
  List<Map<String, dynamic>> _feed = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    final api = context.read<ApiClient>();

    final results = await Future.wait([
      _safe(api, '/social/friends'),
      _safe(api, '/social/requests'),
      _safe(api, '/social/feed'),
    ]);

    if (!mounted) return;

    final friends = _toList(results[0], const ['friends', 'data', 'items']);
    final requests = _toList(results[1], const ['requests', 'data', 'items']);
    final feed = _toList(results[2], const ['feed', 'data', 'items']);

    setState(() {
      _friends = friends;
      _requests = requests;
      _feed = feed;
      _friendsCount = friends.length;
      _requestsCount = requests.length;
      _loading = false;
    });
  }

  Future<dynamic> _safe(ApiClient api, String path) async {
    try {
      final r = await api.get(path);
      return r.data;
    } catch (_) {
      return null;
    }
  }

  List<Map<String, dynamic>> _toList(dynamic raw, List<String> keys) {
    List<Map<String, dynamic>> conv(List l) =>
        l.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    if (raw is List) return conv(raw);
    if (raw is Map) {
      for (final k in keys) {
        final v = raw[k];
        if (v is List) return conv(v);
      }
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(context.t('auto.friends')),
        actions: [
          IconButton(
            tooltip: context.t('auto.find_friends'),
            icon: const Icon(LucideIcons.userPlus),
            onPressed: () => Navigator.pushNamed(context, '/social/add'),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x4),
                child: Column(
                  children: [
                    DbStatGridSkeleton(count: 2, height: 76),
                    SizedBox(height: DbSpace.x4),
                    DbListSkeleton(rows: 4, showAvatar: true),
                  ],
                ),
              )
            : RefreshIndicator(
                key: const ValueKey('loaded'),
                onRefresh: _load,
                color: c.primary,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    _StatsRow(
                        friendsCount: _friendsCount,
                        requestsCount: _requestsCount),
                    const SizedBox(height: DbSpace.x4),
                    const _QuickActions(),
                    if (_requests.isNotEmpty) ...[
                      const SizedBox(height: DbSpace.x4),
                      _RequestsPreview(requests: _requests),
                    ],
                    const SizedBox(height: DbSpace.x4),
                    _FriendsPreview(friends: _friends),
                    const SizedBox(height: DbSpace.x4),
                    _FeedPreview(feed: _feed),
                  ],
                ),
              ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// Stats strip
// ══════════════════════════════════════════════════════════════════════════

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.friendsCount, required this.requestsCount});
  final int friendsCount;
  final int requestsCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
              icon: LucideIcons.users,
              label: context.t('page.friends').toUpperCase(),
              value: '$friendsCount'),
        ),
        const SizedBox(width: DbSpace.x3),
        Expanded(
          child: _StatCard(
            icon: LucideIcons.inbox,
            label: context.t('social.requests').toUpperCase(),
            value: '$requestsCount',
            highlight: requestsCount > 0,
            onTap: requestsCount > 0
                ? () => Navigator.pushNamed(context, '/social/requests')
                : null,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      onTap: onTap,
      padding: const EdgeInsets.all(DbSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EryduSymbol(
                  icon: icon,
                  size: 26,
                  color: highlight ? c.primary : c.textMuted),
              const SizedBox(width: DbSpace.x2),
              Text(label, style: DbType.label.copyWith(color: c.textMuted)),
            ],
          ),
          const SizedBox(height: DbSpace.x2),
          Text(
            value,
            style: DbType.display.copyWith(
              fontSize: 22,
              color: highlight ? c.primary : c.text,
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// Quick actions — 2×2 grid
// ══════════════════════════════════════════════════════════════════════════

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final items = <_QuickActionItem>[
      _QuickActionItem(
          icon: LucideIcons.userPlus,
          label: context.t('auto.add_friend'),
          sub: context.t('auto.find_new_people'),
          route: '/social/add'),
      _QuickActionItem(
          icon: LucideIcons.inbox,
          label: context.t('social.requests'),
          sub: context.t('auto.pending_invites'),
          route: '/social/requests'),
      _QuickActionItem(
          icon: LucideIcons.newspaper,
          label: context.t('auto.activity'),
          sub: context.t('dashboard.friendUpdates'),
          route: '/social/feed'),
      _QuickActionItem(
          icon: LucideIcons.arrowLeftRight,
          label: context.t('auto.compare'),
          sub: context.t('auto.see_your_rank'),
          route: '/social/friends'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.t('auto.jump_to').toUpperCase(),
            style: DbType.label.copyWith(color: c.textMuted)),
        const SizedBox(height: DbSpace.x3),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: DbSpace.x3,
            crossAxisSpacing: DbSpace.x3,
            childAspectRatio: 2.5,
          ),
          itemBuilder: (context, i) => _QuickActionTile(item: items[i]),
        ),
      ],
    );
  }
}

class _QuickActionItem {
  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.sub,
    required this.route,
  });
  final IconData icon;
  final String label;
  final String sub;
  final String route;
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.item});
  final _QuickActionItem item;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      onTap: () => Navigator.pushNamed(context, item.route),
      padding: const EdgeInsets.all(DbSpace.x3),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: c.primarySubtle, borderRadius: DbRadius.rMd),
            alignment: Alignment.center,
            child: Icon(item.icon, size: 18, color: c.primary),
          ),
          const SizedBox(width: DbSpace.x2 + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.title.copyWith(color: c.text, fontSize: 13)),
                const SizedBox(height: 2),
                Text(item.sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.caption
                        .copyWith(color: c.textMuted, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// Requests preview
// ══════════════════════════════════════════════════════════════════════════

class _RequestsPreview extends StatelessWidget {
  const _RequestsPreview({required this.requests});
  final List<Map<String, dynamic>> requests;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: context.t('auto.friend_requests'),
      icon: LucideIcons.inbox,
      badge: requests.length,
      actionLabel: context.t('home.seeAll'),
      onAction: () => Navigator.pushNamed(context, '/social/requests'),
      child: Column(
        children: [
          for (var i = 0; i < requests.length && i < 3; i++) ...[
            if (i > 0) const _RowDivider(),
            _RequestRow(item: requests[i]),
          ],
        ],
      ),
    );
  }
}

class _RequestRow extends StatelessWidget {
  const _RequestRow({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final name = (item['username'] ?? item['name'] ?? context.t('profile.user'))
        .toString();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: DbSpace.x5, vertical: DbSpace.x2 + 2),
      child: Row(
        children: [
          CircleAvatar(
              radius: 18,
              backgroundColor: c.primarySubtle,
              child: Text(initial,
                  style:
                      DbType.title.copyWith(color: c.primary, fontSize: 13))),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DbType.title.copyWith(color: c.text, fontSize: 13.5)),
          ),
          DbButton(
            label: context.t('nav.review'),
            variant: DbButtonVariant.ghost,
            size: DbButtonSize.sm,
            onPressed: () => Navigator.pushNamed(context, '/social/requests'),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// Friends preview
// ══════════════════════════════════════════════════════════════════════════

class _FriendsPreview extends StatelessWidget {
  const _FriendsPreview({required this.friends});
  final List<Map<String, dynamic>> friends;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: context.t('auto.your_friends'),
      icon: LucideIcons.users,
      actionLabel: context.t('home.seeAll'),
      onAction: () => Navigator.pushNamed(context, '/social/friends'),
      child: friends.isEmpty
          ? _EmptyBlock(
              icon: LucideIcons.users,
              title: context.t('auto.no_friends_yet'),
              subtitle: context.t('auto.add_a_few_people_to_get_started'),
              buttonLabel: context.t('auto.find_friends'),
              onTap: () => Navigator.pushNamed(context, '/social/add'),
            )
          : Column(
              children: [
                for (var i = 0; i < friends.length && i < 5; i++) ...[
                  if (i > 0) const _RowDivider(),
                  _FriendRow(item: friends[i]),
                ],
              ],
            ),
    );
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final rawId = item['id'] ?? item['userId'] ?? item['user_id'];
    final id =
        rawId is num ? rawId.toInt() : int.tryParse(rawId?.toString() ?? '');
    final name = (item['username'] ?? item['name'] ?? context.t('profile.user'))
        .toString();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final streak = (item['streak'] as num?)?.toInt();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, '/social/friends'),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: DbSpace.x5, vertical: DbSpace.x2 + 2),
          child: Row(
            children: [
              CircleAvatar(
                  radius: 18,
                  backgroundColor: c.primarySubtle,
                  child: Text(initial,
                      style: DbType.title
                          .copyWith(color: c.primary, fontSize: 13))),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        DbType.title.copyWith(color: c.text, fontSize: 13.5)),
              ),
              if (streak != null && streak > 0)
                Padding(
                  padding: const EdgeInsets.only(right: DbSpace.x2),
                  child: Row(
                    children: [
                      const EryduArt('flame', size: 20, fallback: '🔥'),
                      const SizedBox(width: 2),
                      Text('$streak',
                          style: DbType.caption.copyWith(
                              color: c.textMuted, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              if (id != null)
                IconButton(
                  tooltip: context.t('auto.compare'),
                  icon: Icon(LucideIcons.arrowLeftRight,
                      size: 18, color: c.primary),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    '/social/compare',
                    arguments: {'friendId': id, 'username': name},
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// Feed preview
// ══════════════════════════════════════════════════════════════════════════

class _FeedPreview extends StatelessWidget {
  const _FeedPreview({required this.feed});
  final List<Map<String, dynamic>> feed;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: context.t('auto.recent_activity'),
      icon: LucideIcons.sparkles,
      actionLabel: context.t('home.seeAll'),
      onAction: () => Navigator.pushNamed(context, '/social/feed'),
      child: feed.isEmpty
          ? _EmptyBlock(
              icon: LucideIcons.messageSquare,
              title: context.t('auto.no_activity_yet'),
              subtitle: context.t('auto.your_friends_havent_posted_anything'),
            )
          : Column(
              children: [
                for (var i = 0; i < feed.length && i < 5; i++) ...[
                  if (i > 0) const _RowDivider(),
                  _FeedRow(item: feed[i]),
                ],
              ],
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

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: DbSpace.x5, vertical: DbSpace.x2 + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration:
                BoxDecoration(color: c.surfaceAlt, borderRadius: DbRadius.rMd),
            alignment: Alignment.center,
            child: Text(icon, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: DbType.body.copyWith(color: c.text, fontSize: 13),
                    children: [
                      TextSpan(
                          text: username,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const TextSpan(text: ' '),
                      TextSpan(text: title),
                    ],
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.caption.copyWith(color: c.textMuted)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// Reusable shells
// ══════════════════════════════════════════════════════════════════════════

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.icon,
    required this.child,
    this.badge,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final IconData icon;
  final Widget child;
  final int? badge;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                DbSpace.x5, DbSpace.x4, DbSpace.x3, DbSpace.x3),
            child: Row(
              children: [
                Icon(icon, size: 16, color: c.textMuted),
                const SizedBox(width: DbSpace.x2),
                Text(title, style: DbType.title.copyWith(color: c.text)),
                if (badge != null && badge! > 0) ...[
                  const SizedBox(width: DbSpace.x2),
                  DbPill(label: '$badge', color: c.primary, filled: true),
                ],
                const Spacer(),
                if (actionLabel != null && onAction != null)
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      padding:
                          const EdgeInsets.symmetric(horizontal: DbSpace.x2),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(actionLabel!,
                        style: DbType.caption.copyWith(
                            color: c.primary, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: c.border),
          child,
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();
  @override
  Widget build(BuildContext context) => Divider(
      height: 1,
      color: DbColors.of(context).border,
      indent: DbSpace.x5,
      endIndent: DbSpace.x5);
}

class _EmptyBlock extends StatelessWidget {
  const _EmptyBlock({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.buttonLabel,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final String? buttonLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x4),
      child: DbEmptyState(
        icon: icon,
        title: title,
        body: subtitle,
        actionLabel: buttonLabel,
        onAction: onTap,
      ),
    );
  }
}
