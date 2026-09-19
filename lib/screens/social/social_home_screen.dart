import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';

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

  // ── Palette (mirrors dashboard tokens) ──
  static const paper = Color(0xFFFAFAFA);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const primary = Color(0xFF059669);
  static const primaryBg = Color(0xFFECFDF5);
  static const primaryInk = Color(0xFF064E3B);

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
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        titleSpacing: 20,
        title: const Text(
          'Friends',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: ink,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Find friends',
            icon: const Icon(Icons.person_add_alt),
            onPressed: () => Navigator.pushNamed(context, '/social/add'),
          ),
          const SizedBox(width: 8),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: _HairLine(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              color: primary,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  _StatsRow(
                    friendsCount: _friendsCount,
                    requestsCount: _requestsCount,
                  ),
                  const SizedBox(height: 16),
                  const _QuickActions(),
                  if (_requests.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _RequestsPreview(requests: _requests),
                  ],
                  const SizedBox(height: 16),
                  _FriendsPreview(friends: _friends),
                  const SizedBox(height: 16),
                  _FeedPreview(feed: _feed),
                ],
              ),
            ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════

class _HairLine extends StatelessWidget {
  const _HairLine();
  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: _SocialHomeScreenState.line);
}

// ══════════════════════════════════════════════════════════════════════════
// Stats strip
// ══════════════════════════════════════════════════════════════════════════

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.friendsCount,
    required this.requestsCount,
  });
  final int friendsCount;
  final int requestsCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.people_alt,
            label: 'FRIENDS',
            value: '$friendsCount',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.inbox,
            label: 'REQUESTS',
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
    const ink = _SocialHomeScreenState.ink;
    const slate = _SocialHomeScreenState.slate;
    const line = _SocialHomeScreenState.line;
    const surface = _SocialHomeScreenState.surface;
    const primary = _SocialHomeScreenState.primary;

    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: highlight ? primary : slate),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.w600,
                  color: slate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: highlight ? primary : ink,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: card,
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
    const slate = _SocialHomeScreenState.slate;
    final items = <_QuickActionItem>[
      const _QuickActionItem(
        icon: Icons.person_add_alt,
        label: 'Add friend',
        sub: 'Find new people',
        route: '/social/add',
      ),
      const _QuickActionItem(
        icon: Icons.inbox,
        label: 'Requests',
        sub: 'Pending invites',
        route: '/social/requests',
      ),
      const _QuickActionItem(
        icon: Icons.dynamic_feed,
        label: 'Activity',
        sub: 'Friend updates',
        route: '/social/feed',
      ),
      const _QuickActionItem(
        icon: Icons.compare_arrows,
        label: 'Compare',
        sub: 'See your rank',
        route: '/social/friends',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'JUMP TO',
          style: TextStyle(
            fontSize: 10.5,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w600,
            color: slate,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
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
    const surface = _SocialHomeScreenState.surface;
    const line = _SocialHomeScreenState.line;
    const ink = _SocialHomeScreenState.ink;
    const slate = _SocialHomeScreenState.slate;
    const primary = _SocialHomeScreenState.primary;
    const primaryBg = _SocialHomeScreenState.primaryBg;

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.pushNamed(context, item.route),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: line),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: primaryBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(item.icon, size: 18, color: primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: slate,
                      ),
                    ),
                  ],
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
// Requests preview
// ══════════════════════════════════════════════════════════════════════════

class _RequestsPreview extends StatelessWidget {
  const _RequestsPreview({required this.requests});
  final List<Map<String, dynamic>> requests;

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Friend requests',
      icon: Icons.inbox,
      badge: requests.length,
      actionLabel: 'See all',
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
    const ink = _SocialHomeScreenState.ink;
    const slate = _SocialHomeScreenState.slate;
    const primary = _SocialHomeScreenState.primary;
    const primaryBg = _SocialHomeScreenState.primaryBg;
    const primaryInk = _SocialHomeScreenState.primaryInk;

    final name = (item['username'] ?? item['name'] ?? 'User').toString();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: primaryBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: primaryInk,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/social/requests'),
            style: TextButton.styleFrom(
              foregroundColor: primary,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 30),
            ),
            child: const Text(
              'Review',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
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
      title: 'Your friends',
      icon: Icons.people_alt,
      actionLabel: 'See all',
      onAction: () => Navigator.pushNamed(context, '/social/friends'),
      child: friends.isEmpty
          ? _EmptyBlock(
              emoji: '👥',
              title: 'No friends yet',
              subtitle: 'Add a few people to get started',
              buttonLabel: 'Find friends',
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
    const ink = _SocialHomeScreenState.ink;
    const slate = _SocialHomeScreenState.slate;
    const primary = _SocialHomeScreenState.primary;
    const primaryBg = _SocialHomeScreenState.primaryBg;
    const primaryInk = _SocialHomeScreenState.primaryInk;

    final id = item['id'] ?? item['userId'] ?? item['user_id'];
    final name = (item['username'] ?? item['name'] ?? 'User').toString();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final streak = (item['streak'] as num?)?.toInt();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, '/social/friends'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: primaryBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: primaryInk,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
              ),
              if (streak != null && streak > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department,
                        size: 14,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$streak',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: slate,
                        ),
                      ),
                    ],
                  ),
                ),
              if (id != null)
                IconButton(
                  tooltip: 'Compare',
                  icon: const Icon(Icons.compare_arrows,
                      size: 18, color: primary),
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      '/social/compare',
                      arguments: {'userId': id},
                    );
                  },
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
      title: 'Recent activity',
      icon: Icons.auto_awesome,
      actionLabel: 'See all',
      onAction: () => Navigator.pushNamed(context, '/social/feed'),
      child: feed.isEmpty
          ? const _EmptyBlock(
              emoji: '📭',
              title: 'No activity yet',
              subtitle: 'Your friends haven\'t posted anything',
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
    const ink = _SocialHomeScreenState.ink;
    const slate = _SocialHomeScreenState.slate;

    final icon = (item['icon'] ?? '✨').toString();
    final username = (item['username'] ?? '').toString();
    final title = (item['title'] ?? '').toString();
    final subtitle = item['subtitle']?.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFF4F4F5),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(icon, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: const TextStyle(fontSize: 13, color: ink),
                    children: [
                      TextSpan(
                        text: username,
                        style: const TextStyle(fontWeight: FontWeight.w600),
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
                    style: const TextStyle(fontSize: 11.5, color: slate),
                  ),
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
    const surface = _SocialHomeScreenState.surface;
    const line = _SocialHomeScreenState.line;
    const ink = _SocialHomeScreenState.ink;
    const slate = _SocialHomeScreenState.slate;
    const primary = _SocialHomeScreenState.primary;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 12),
            child: Row(
              children: [
                Icon(icon, size: 16, color: slate),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: ink,
                  ),
                ),
                if (badge != null && badge! > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                if (actionLabel != null && onAction != null)
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: primary,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      actionLabel!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const _RowDivider(),
          child,
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();
  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: _SocialHomeScreenState.line);
}

class _EmptyBlock extends StatelessWidget {
  const _EmptyBlock({
    required this.emoji,
    required this.title,
    required this.subtitle,
    this.buttonLabel,
    this.onTap,
  });
  final String emoji;
  final String title;
  final String subtitle;
  final String? buttonLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const ink = _SocialHomeScreenState.ink;
    const slate = _SocialHomeScreenState.slate;
    const primary = _SocialHomeScreenState.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 30)),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: slate),
          ),
          if (buttonLabel != null && onTap != null) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(foregroundColor: primary),
              child: Text(
                buttonLabel!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
