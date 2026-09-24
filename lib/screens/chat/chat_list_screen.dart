import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/db/db.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});
  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().init();
    });
  }

  String _timeAgo(DateTime? dt) {
    if (dt == null) return '';
    final d = DateTime.now().difference(dt);
    if (d.inMinutes < 1) return 'now';
    if (d.inHours < 1) return '${d.inMinutes}m';
    if (d.inDays < 1) return '${d.inHours}h';
    if (d.inDays < 7) return '${d.inDays}d';
    return '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Column(
      children: [
        // Screen-specific actions live here, in the screen, rather than
        // stacked into the shared app bar — Search and New chat are the
        // two things people reach for often; Starred sits behind the
        // overflow since it's used far less.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DbSpace.x5, DbSpace.x4, DbSpace.x2, DbSpace.x3,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(context.t('auto.chats'), style: DbType.heading.copyWith(color: c.text)),
              ),
              IconButton(
                icon: const Icon(LucideIcons.search, size: 22),
                color: c.textMuted,
                tooltip: context.t('auto.search_chats'),
                onPressed: () => Navigator.pushNamed(context, '/chat/search'),
              ),
              IconButton(
                icon: const Icon(LucideIcons.squarePen, size: 22),
                color: c.textMuted,
                tooltip: context.t('auto.new_chat'),
                onPressed: () => Navigator.pushNamed(context, '/chat/new'),
              ),
              PopupMenuButton<void>(
                tooltip: context.t('auto.more'),
                icon: Icon(LucideIcons.moreVertical, size: 22, color: c.textMuted),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0)),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    onTap: () => Navigator.pushNamed(context, '/chat/starred'),
                    child: Row(
                      children: [
                        Icon(LucideIcons.star, size: 18, color: c.textMuted),
                        const SizedBox(width: DbSpace.x3),
                        Text(context.t('chat.starredMessages')),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(child: _ChatListBody(timeAgo: _timeAgo)),
      ],
    );
  }
}

class _ChatListBody extends StatelessWidget {
  const _ChatListBody({required this.timeAgo});
  final String Function(DateTime?) timeAgo;

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatProvider>(
      builder: (context, chat, _) {
        Widget child;
        if (chat.loadingList && chat.conversations.isEmpty) {
          child = const Padding(
            key: ValueKey('loading'),
            padding: EdgeInsets.all(DbSpace.x5),
            child: DbListSkeleton(rows: 6, showAvatar: true),
          );
        } else if (chat.conversations.isEmpty) {
          child = DbEmptyState(
            key: const ValueKey('empty'),
            icon: LucideIcons.messageCircle,
            title: context.t('auto.no_conversations_yet'),
            body: context.t('auto.start_chatting_with_friends_from_the_social_page'),
            actionLabel: context.t('auto.start_a_chat'),
            onAction: () => Navigator.pushNamed(context, '/chat/new'),
          );
        } else {
          child = RefreshIndicator(
            key: const ValueKey('loaded'),
            onRefresh: chat.loadConversations,
            color: DbColors.of(context).primary,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: DbSpace.x2),
              itemCount: chat.conversations.length,
              separatorBuilder: (_, __) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5),
                child: Divider(height: 1, color: DbColors.of(context).border),
              ),
              itemBuilder: (context, i) {
                final c = chat.conversations[i];
                final name = c.displayName(myId: chat.myUserId);
                final hasUnread = c.unreadCount > 0;
                return _ChatRow(
                  name: name,
                  isGroup: c.isGroup,
                  avatarUrl: c.avatar,
                  preview: c.lastMessagePreview ?? context.t('auto.no_messages_yet'),
                  timestamp: timeAgo(c.lastMessageAt),
                  unreadCount: c.unreadCount,
                  muted: c.muted,
                  hasUnread: hasUnread,
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/chat/thread',
                    arguments: {'chatId': c.id},
                  ),
                );
              },
            ),
          );
        }
        return AnimatedSwitcher(
          duration: DbMotion.base,
          switchInCurve: DbMotion.easeOut,
          switchOutCurve: DbMotion.easeIn,
          child: child,
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Chat row
// ═══════════════════════════════════════════════════════════════════
class _ChatRow extends StatelessWidget {
  const _ChatRow({
    required this.name,
    required this.isGroup,
    required this.preview,
    required this.timestamp,
    required this.unreadCount,
    required this.muted,
    required this.hasUnread,
    required this.onTap,
    this.avatarUrl,
  });

  final String name;
  final bool isGroup;
  final String? avatarUrl;
  final String preview;
  final String timestamp;
  final int unreadCount;
  final bool muted;
  final bool hasUnread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5, vertical: DbSpace.x3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ChatAvatar(name: name, isGroup: isGroup, avatarUrl: avatarUrl),
              const SizedBox(width: DbSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.title.copyWith(
                              color: c.text,
                              fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (muted) ...[
                          const SizedBox(width: 4),
                          Icon(LucideIcons.bellOff, size: 14, color: c.textFaint),
                        ],
                        if (timestamp.isNotEmpty) ...[
                          const SizedBox(width: DbSpace.x2),
                          Text(
                            timestamp,
                            style: DbType.label.copyWith(
                              color: hasUnread ? c.primary : c.textFaint,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.caption.copyWith(
                              color: hasUnread ? c.text : c.textMuted,
                              fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                        if (unreadCount > 0) ...[
                          const SizedBox(width: DbSpace.x2),
                          DbPill(
                            label: unreadCount > 99 ? '99+' : '$unreadCount',
                            color: c.primary,
                            filled: true,
                          ),
                        ],
                      ],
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