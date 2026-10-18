import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../models/social.dart';
import '../../providers/social_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/db/db.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SocialProvider>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final strings = context.watch<LocaleProvider>().strings;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(strings.t('nav.friends')),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.userPlus),
            tooltip: strings.t('auto.add_friend'),
            onPressed: () => Navigator.pushNamed(context, '/social/add'),
          ),
        ],
      ),
      body: SafeArea(
        child: Consumer<SocialProvider>(
          builder: (context, social, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return RefreshIndicator(
                  onRefresh: () => social.loadAll(),
                  color: c.primary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                      vertical: wide ? DbSpace.x8 : DbSpace.x5,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 700),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t('ui.friend', {'v0': (social.friends.length).toString()}),
                              style: DbType.body.copyWith(color: c.textMuted),
                            ),
                            const SizedBox(height: DbSpace.x5),

                            // Requests banner
                            if (social.incomingRequests.isNotEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.only(bottom: DbSpace.x4),
                                child: DbCard(
                                  onTap: () => Navigator.pushNamed(
                                      context, '/social/requests'),
                                  color: c.primarySubtle,
                                  borderColor: c.primary,
                                  padding: const EdgeInsets.all(DbSpace.x4),
                                  child: Row(
                                    children: [
                                      Icon(LucideIcons.bellRing,
                                          color: c.primary),
                                      const SizedBox(width: DbSpace.x3),
                                      Expanded(
                                        child: Text(
                                          context.t('ui.pending_friend_request', {'v0': (social.incomingRequests.length).toString()}),
                                          style: DbType.title
                                              .copyWith(color: c.text),
                                        ),
                                      ),
                                      Icon(LucideIcons.chevronRight,
                                          color: c.primary),
                                    ],
                                  ),
                                ),
                              ),

                            AnimatedSwitcher(
                              duration: DbMotion.base,
                              switchInCurve: DbMotion.easeOut,
                              switchOutCurve: DbMotion.easeIn,
                              child: social.loading && social.friends.isEmpty
                                  ? const Padding(
                                      key: ValueKey('loading'),
                                      padding: EdgeInsets.symmetric(
                                          vertical: DbSpace.x2),
                                      child: DbListSkeleton(
                                          rows: 5, showAvatar: true),
                                    )
                                  : (social.error != null &&
                                          social.friends.isEmpty)
                                      ? DbEmptyState(
                                          key: const ValueKey('error'),
                                          icon: LucideIcons.wifiOff,
                                          title: context.t('ui.couldn_t_load_friends'),
                                          body: social.error,
                                          actionLabel:
                                              strings.t('common.retry'),
                                          onAction: () => social.loadAll(),
                                        )
                                      : social.friends.isEmpty
                                          ? DbEmptyState(
                                              key: const ValueKey('empty'),
                                              icon: LucideIcons.users,
                                              title: strings
                                                  .t('auto.no_friends_yet'),
                                              body: strings.t(
                                                  'auto.add_friends_to_compare_progress_and_stay_motivated'),
                                              actionLabel: strings
                                                  .t('auto.add_a_friend'),
                                              onAction: () =>
                                                  Navigator.pushNamed(
                                                      context, '/social/add'),
                                            )
                                          : Column(
                                              key: const ValueKey('loaded'),
                                              children: social.friends
                                                  .map((f) => Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(
                                                                bottom:
                                                                    DbSpace.x3),
                                                        child: _FriendCard(
                                                            friend: f,
                                                            onMore: () =>
                                                                _showFriendActions(
                                                                    f)),
                                                      ))
                                                  .toList(),
                                            ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _showFriendActions(Friend f) {
    final c = DbColors.of(context);
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(LucideIcons.arrowLeftRight, color: c.primary),
              title: Text(context.t('auto.compare_progress')),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(
                  context,
                  '/social/compare',
                  arguments: {'friendId': f.id, 'username': f.username},
                );
              },
            ),
            ListTile(
              leading: Icon(LucideIcons.userMinus, color: c.danger),
              title: Text(context.t('auto.remove_friend'),
                  style: TextStyle(color: c.danger)),
              onTap: () async {
                Navigator.pop(context);
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text(context.t('auto.remove_friend_2')),
                    content: Text(context.t('ui.remove_from_your_friends', {'v0': (f.username).toString()})),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(context.t('common.cancel')),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(context.t('common.remove'),
                            style: TextStyle(color: c.danger)),
                      ),
                    ],
                  ),
                );
                if (confirm == true && mounted) {
                  await context.read<SocialProvider>().removeFriend(f.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _FriendCard extends StatelessWidget {
  const _FriendCard({required this.friend, required this.onMore});
  final Friend friend;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x4),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
                color: c.primarySubtle, borderRadius: DbRadius.rLg),
            child: Center(
              child: Text(
                friend.username.isNotEmpty
                    ? friend.username[0].toUpperCase()
                    : '?',
                style: DbType.display.copyWith(color: c.primary, fontSize: 22),
              ),
            ),
          ),
          const SizedBox(width: DbSpace.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(friend.username,
                    style: DbType.titleLg.copyWith(color: c.text)),
                const SizedBox(height: DbSpace.x1),
                Row(
                  children: [
                    _socialStats(friend.streak, friend.totalXp, c.textMuted),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(LucideIcons.moreHorizontal, color: c.textMuted),
            onPressed: onMore,
          ),
        ],
      ),
    );
  }
}

/// Consistent compact stat symbols shared with the learning UI.
Widget _socialStats(int streak, int xp, Color color) => Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 5,
      runSpacing: 2,
      children: [
        const Icon(LucideIcons.flame, size: 13, color: Color(0xFFE88A28)),
        Text('$streak', style: DbType.caption.copyWith(color: color)),
        const SizedBox(width: 5),
        const Icon(LucideIcons.star, size: 13, color: Color(0xFFE4A42A)),
        Text('$xp', style: DbType.caption.copyWith(color: color)),
      ],
    );
