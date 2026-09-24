import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/i18n/l10n.dart';
import '../../providers/chat_provider.dart';
import '../../models/chat.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/db/db.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});
  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  String _tab = 'all';
  String _search = '';
  List<Map<String, dynamic>> _messageHits = [];
  bool _searchingMessages = false;

  Future<void> _runMessageSearch(String q) async {
    if (q.trim().length < 2) {
      setState(() {
        _messageHits = [];
        _searchingMessages = false;
      });
      return;
    }
    setState(() => _searchingMessages = true);
    try {
      final api = context.read<ChatProvider>().api;
      final res = await api
          .get('/chat/search', queryParams: {'q': q.trim(), 'limit': 30});
      if (!mounted) return;
      setState(() {
        _messageHits = (res.data as List?)?.cast<Map<String, dynamic>>() ?? [];
        _searchingMessages = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _messageHits = [];
        _searchingMessages = false;
      });
    }
  }

  void _onSearchChanged(String v) {
    setState(() => _search = v);
    _runMessageSearch(v);
  }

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
            DbSpace.x5,
            DbSpace.x4,
            DbSpace.x2,
            DbSpace.x3,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(context.t('auto.chats'),
                    style: DbType.heading.copyWith(color: c.text)),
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
                icon: Icon(LucideIcons.moreVertical,
                    size: 22, color: c.textMuted),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DbSpace.x5,
            0,
            DbSpace.x5,
            DbSpace.x3,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: c.surfaceAlt,
              borderRadius: DbRadius.rPill,
            ),
            padding: const EdgeInsets.symmetric(horizontal: DbSpace.x4),
            child: Row(
              children: [
                Icon(LucideIcons.search, size: 18, color: c.textMuted),
                const SizedBox(width: DbSpace.x2),
                Expanded(
                  child: TextField(
                    onChanged: _onSearchChanged,
                    style: DbType.body.copyWith(color: c.text),
                    decoration: InputDecoration(
                      hintText: context.t('chat.searchChats'),
                      hintStyle: DbType.body.copyWith(color: c.textFaint),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: DbSpace.x3),
                    ),
                  ),
                ),
                if (_search.isNotEmpty)
                  IconButton(
                    icon: Icon(LucideIcons.x, size: 16, color: c.textMuted),
                    onPressed: () {
                      setState(() {
                        _search = '';
                        _messageHits = [];
                      });
                      FocusScope.of(context).unfocus();
                    },
                  ),
              ],
            ),
          ),
        ),
        Consumer<ChatProvider>(
          builder: (context, chatProv, _) {
            final convs = chatProv.conversations;
            return _ChatTabsRow(
              active: _tab,
              onChanged: (t) => setState(() => _tab = t),
              counts: {
                'all': convs.where((c) => !c.isArchived).length,
                'unread': convs
                    .where((c) =>
                        (c.unreadCount > 0 || c.markedUnread) &&
                        !c.isArchived)
                    .length,
                'favorites':
                    convs.where((c) => c.isFavorite && !c.isArchived).length,
                'groups':
                    convs.where((c) => c.isGroup && !c.isArchived).length,
                'archived': convs.where((c) => c.isArchived).length,
              },
            );
          },
        ),
        Expanded(
          child: _ChatListBody(
            timeAgo: _timeAgo,
            tab: _tab,
            search: _search,
            messageHits: _messageHits,
            searchingMessages: _searchingMessages,
          ),
        ),
      ],
    );
  }
}

class _ChatListBody extends StatefulWidget {
  const _ChatListBody({
    required this.timeAgo,
    this.tab = 'all',
    this.search = '',
    this.messageHits = const [],
    this.searchingMessages = false,
  });
  final String Function(DateTime?) timeAgo;
  final String tab;
  final String search;
  final List<Map<String, dynamic>> messageHits;
  final bool searchingMessages;

  @override
  State<_ChatListBody> createState() => _ChatListBodyState();
}

class _ChatListBodyState extends State<_ChatListBody> {
  Map<int, String> _drafts = {};
  bool _draftsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadDrafts();
  }

  Future<void> _loadDrafts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((k) => k.startsWith('chat_draft_'));
      final m = <int, String>{};
      for (final k in keys) {
        final id = int.tryParse(k.replaceFirst('chat_draft_', ''));
        final v = prefs.getString(k);
        if (id != null && v != null && v.trim().isNotEmpty) {
          m[id] = v;
        }
      }
      if (mounted) {
        setState(() {
          _drafts = m;
          _draftsLoaded = true;
        });
      }
    } catch (_) {}
  }

  String Function(DateTime?) get timeAgo => widget.timeAgo;
  String get tab => widget.tab;
  String get search => widget.search;
  List<Map<String, dynamic>> get messageHits => widget.messageHits;
  bool get searchingMessages => widget.searchingMessages;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_draftsLoaded) _loadDrafts();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (search.trim().length >= 2)
          _MessageHitsSection(
            hits: messageHits,
            loading: searchingMessages,
          ),
        Expanded(child: _buildConversationList(context)),
      ],
    );
  }

  Widget _buildConversationList(BuildContext context) {
    return Consumer<ChatProvider>(
      builder: (context, chat, _) {
        // ── Tab filter (matches React's tabFiltered) ──
        final q = search.trim().toLowerCase();
        var all = chat.conversations;
        if (q.isNotEmpty) {
          all = all.where((c) {
            final n = c.displayName(myId: chat.myUserId).toLowerCase();
            final p = (c.lastMessagePreview ?? '').toLowerCase();
            return n.contains(q) || p.contains(q);
          }).toList();
        }
        final List<Conversation> filtered;
        switch (tab) {
          case 'unread':
            // Matches the row's own `hasUnread` — a chat manually marked
            // unread has unreadCount 0 (the newest messages are the
            // user's own) but must still surface here.
            filtered = all
                .where((c) =>
                    (c.unreadCount > 0 || c.markedUnread) && !c.isArchived)
                .toList();
            break;
          case 'favorites':
            filtered = all.where((c) => c.isFavorite && !c.isArchived).toList();
            break;
          case 'groups':
            filtered = all.where((c) => c.isGroup && !c.isArchived).toList();
            break;
          case 'archived':
            filtered = all.where((c) => c.isArchived).toList();
            break;
          default:
            filtered = all.where((c) => !c.isArchived).toList();
        }

        Widget child;
        if (chat.loadingList && chat.conversations.isEmpty) {
          child = const Padding(
            key: ValueKey('loading'),
            padding: EdgeInsets.all(DbSpace.x5),
            child: DbListSkeleton(rows: 6, showAvatar: true),
          );
        } else if (filtered.isEmpty) {
          child = DbEmptyState(
            key: const ValueKey('empty'),
            icon: LucideIcons.messageCircle,
            title: context.t('auto.no_conversations_yet'),
            body: context
                .t('auto.start_chatting_with_friends_from_the_social_page'),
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
              itemCount: filtered.length,
              separatorBuilder: (_, __) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5),
                child: Divider(height: 1, color: DbColors.of(context).border),
              ),
              itemBuilder: (context, i) {
                final c = filtered[i];
                final name = c.displayName(myId: chat.myUserId);
                // A chat can be "unread" either because there are
                // unread messages, or because the user manually marked
                // it unread (which the badge count alone can't express
                // when the newest messages are the user's own).
                final hasUnread = c.unreadCount > 0 || c.markedUnread;
                final draft = _drafts[c.id];
                final effectivePreview =
                    (draft != null && draft.trim().isNotEmpty)
                        ? draft.trim()
                        : (c.lastMessagePreview ??
                            context.t('auto.no_messages_yet'));
                return _ChatRow(
                  name: name,
                  isGroup: c.isGroup,
                  avatarUrl: c.avatar,
                  preview: effectivePreview,
                  isDraft: draft != null && draft.trim().isNotEmpty,
                  timestamp: timeAgo(c.lastMessageAt),
                  unreadCount: c.unreadCount,
                  muted: c.muted,
                  hasUnread: hasUnread,
                  isPinned: c.isPinned,
                  isFavorite: c.isFavorite,
                  isArchived: c.isArchived,
                  lastMessageIsMe: c.lastMessageIsMe,
                  lastMessageRead: c.lastMessageRead,
                  isBlocked: false, // populated by row menu flow
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/chat/thread',
                    arguments: {'chatId': c.id},
                  ),
                  onLongPress: () => _showRowMenu(context, chat, c),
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
//  Message search results — matches from message bodies, distinct from
//  the conversation-name/preview filter above.
// ═══════════════════════════════════════════════════════════════════
class _MessageHitsSection extends StatelessWidget {
  const _MessageHitsSection({required this.hits, required this.loading});
  final List<Map<String, dynamic>> hits;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (!loading && hits.isEmpty) return const SizedBox.shrink();
    final c = DbColors.of(context);
    return Container(
      constraints: const BoxConstraints(maxHeight: 240),
      margin: const EdgeInsets.fromLTRB(DbSpace.x5, 0, DbSpace.x5, DbSpace.x3),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: DbRadius.rLg,
        border: Border.all(color: c.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x2),
            child: Row(
              children: [
                Text(
                  context.t('chat.messages'),
                  style: DbType.label.copyWith(color: c.textMuted),
                ),
                if (loading) ...[
                  const SizedBox(width: DbSpace.x2),
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: c.textFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (hits.isNotEmpty)
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: hits.length,
                itemBuilder: (context, i) {
                  final h = hits[i];
                  final convId = h['conversationId'] as int?;
                  final title = (h['conversationType'] == 'direct'
                          ? h['senderUsername']
                          : h['conversationTitle']) ??
                      h['senderUsername'] ??
                      '';
                  return InkWell(
                    onTap: convId == null
                        ? null
                        : () => Navigator.pushNamed(
                              context,
                              '/chat/thread',
                              arguments: {
                                'chatId': convId,
                                if (h['id'] != null) 'messageId': h['id'],
                              },
                            ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DbSpace.x4,
                        vertical: DbSpace.x2,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$title',
                            style: DbType.title.copyWith(color: c.text),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            (h['body'] as String?) ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.caption.copyWith(color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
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
    this.isPinned = false,
    this.isFavorite = false,
    this.isArchived = false,
    this.lastMessageIsMe = false,
    this.lastMessageRead = false,
    this.isBlocked = false,
    this.isDraft = false,
    this.onLongPress,
  });

  final String name;
  final bool isGroup;
  final String? avatarUrl;
  final String preview;
  final String timestamp;
  final int unreadCount;
  final bool muted;
  final bool hasUnread;
  final bool isPinned;
  final bool isFavorite;
  final bool isArchived;
  final bool lastMessageIsMe;
  final bool lastMessageRead;
  final bool isBlocked;
  final bool isDraft;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
              start: 16, top: 14, bottom: 14, end: 48),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: hasUnread
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: c.primary,
                          width: 2,
                        ),
                      )
                    : null,
                child: ChatAvatar(
                  name: name,
                  isGroup: isGroup,
                  avatarUrl: avatarUrl,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        if (isPinned) ...[
                          Transform.rotate(
                            angle: 0.7854,
                            child: Icon(LucideIcons.pin,
                                size: 13, color: c.textMuted, fill: 1),
                          ),
                          const SizedBox(width: 4),
                        ],
                        if (isFavorite) ...[
                          Icon(LucideIcons.star,
                              size: 12,
                              color: const Color(0xFFF59E0B),
                              fill: 1),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.title.copyWith(
                              color: c.text,
                              fontWeight:
                                  hasUnread ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (muted) ...[
                          const SizedBox(width: 4),
                          Icon(LucideIcons.bellOff,
                              size: 14, color: c.textFaint),
                        ],
                        if (timestamp.isNotEmpty) ...[
                          const SizedBox(width: DbSpace.x2),
                          Text(
                            timestamp,
                            style: DbType.label.copyWith(
                              color: hasUnread ? c.primary : c.textFaint,
                              fontSize: 11.5,
                              fontWeight:
                                  hasUnread ? FontWeight.w600 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (isDraft) ...[
                          Text(
                            '${context.t('chat.draft')}:',
                            style: DbType.label.copyWith(
                              color: const Color(0xFFE11D48),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0,
                            ),
                          ),
                          const SizedBox(width: 4),
                        ] else if (lastMessageIsMe) ...[
                          Icon(
                            lastMessageRead
                                ? LucideIcons.checkCheck
                                : LucideIcons.check,
                            size: 15,
                            color: lastMessageRead
                                ? const Color(0xFF53BDEB)
                                : c.textFaint,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.caption.copyWith(
                              color: hasUnread ? c.text : c.textMuted,
                              fontSize: 13.5,
                              height: 1.35,
                              fontWeight:
                                  hasUnread ? FontWeight.w500 : FontWeight.w400,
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

// ═══════════════════════════════════════════════════════════════════
//  Row actions bottom sheet (long-press a chat row)
// ═══════════════════════════════════════════════════════════════════
Future<void> _showRowMenu(
  BuildContext context,
  ChatProvider chat,
  Conversation conv,
) async {
  final c = DbColors.of(context);
  final isGroup = conv.isGroup;
  final other = conv.otherParticipant(myId: chat.myUserId);

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: c.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DbSpace.x5, 0, DbSpace.x5, DbSpace.x2),
              child: Text(
                conv.displayName(myId: chat.myUserId),
                style: DbType.titleLg.copyWith(color: c.text),
              ),
            ),
            _MenuTile(
              icon: LucideIcons.pin,
              label: conv.isPinned
                  ? context.t('chat.menu.unpinChat')
                  : context.t('chat.menu.pinChat'),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await chat.pinConversation(conv.id, !conv.isPinned);
                if (!context.mounted) return;
                _showSnack(
                    context,
                    ok
                        ? (conv.isPinned
                            ? context.t('chat.unpinned')
                            : context.t('chat.pinned'))
                        : context.t('chat.failed'));
              },
            ),
            _MenuTile(
              icon: LucideIcons.star,
              label: conv.isFavorite
                  ? context.t('chat.menu.removeFavorite')
                  : context.t('chat.menu.addFavorite'),
              onTap: () async {
                Navigator.pop(ctx);
                final ok =
                    await chat.favoriteConversation(conv.id, !conv.isFavorite);
                if (!context.mounted) return;
                _showSnack(
                    context,
                    ok
                        ? (conv.isFavorite
                            ? context.t('chat.menu.removedFavorite')
                            : context.t('chat.menu.addedFavorite'))
                        : context.t('chat.failed'));
              },
            ),
            _MenuTile(
              icon: conv.muted ? LucideIcons.bellOff : LucideIcons.bell,
              label: conv.muted
                  ? context.t('chat.menu.unmute')
                  : context.t('chat.menu.muteNotifications'),
              onTap: () async {
                Navigator.pop(ctx);
                if (conv.muted) {
                  await chat.muteConversation(conv.id, false);
                } else {
                  await chat.muteConversation(conv.id, true, duration: '8h');
                }
                if (!context.mounted) return;
                _showSnack(context, context.t('chat.conversationMuted'));
              },
            ),
            _MenuTile(
              // No translation key exists server-side for the "read"
              // direction yet (strings.t() falls back to the raw key,
              // matching a couple of other literals already in this
              // file), so this uses a plain English fallback like those.
              icon: LucideIcons.mailOpen,
              label: (conv.unreadCount > 0 || conv.markedUnread)
                  ? context.strings.has('chat.menu.markRead')
                      ? context.t('chat.menu.markRead')
                      : 'Mark as read'
                  : context.t('chat.menu.markUnread'),
              onTap: () async {
                Navigator.pop(ctx);
                final markingUnread =
                    !(conv.unreadCount > 0 || conv.markedUnread);
                final ok = markingUnread
                    ? await chat.markConversationUnread(conv.id)
                    : await chat.markConversationRead(conv.id);
                if (!context.mounted) return;
                _showSnack(
                    context,
                    ok
                        ? (markingUnread
                            ? context.t('chat.markedUnread')
                            : 'Marked as read')
                        : context.t('chat.failed'));
              },
            ),
            _MenuTile(
              icon: LucideIcons.archive,
              label: conv.isArchived
                  ? context.t('chat.menu.unarchive')
                  : context.t('chat.menu.archive'),
              onTap: () async {
                Navigator.pop(ctx);
                final ok =
                    await chat.archiveConversation(conv.id, !conv.isArchived);
                if (!context.mounted) return;
                _showSnack(
                    context,
                    ok
                        ? (conv.isArchived
                            ? context.t('chat.unarchived')
                            : context.t('chat.archived'))
                        : context.t('chat.failed'));
              },
            ),
            _MenuTile(
              icon: LucideIcons.trash2,
              label: context.t('chat.menu.clearChat'),
              danger: true,
              onTap: () async {
                Navigator.pop(ctx);
                final confirmed = await _confirm(
                    context, context.t('chat.menu.clearedConfirm'));
                if (!confirmed) return;
                final ok = await chat.clearConversation(conv.id);
                if (!context.mounted) return;
                _showSnack(
                    context,
                    ok
                        ? context.t('chat.menu.clearedChat')
                        : context.t('chat.failed'));
              },
            ),
            if (!isGroup && other != null)
              _MenuTile(
                icon: LucideIcons.ban,
                label: context.t('chat.menu.block'),
                danger: true,
                onTap: () async {
                  Navigator.pop(ctx);
                  final confirmed = await _confirm(
                      context, context.t('chat.menu.blockConfirm'));
                  if (!confirmed) return;
                  final ok = await chat.blockUser(other.id);
                  if (!context.mounted) return;
                  _showSnack(
                      context,
                      ok
                          ? context.t('chat.menu.blockedUser')
                          : context.t('chat.failed'));
                },
              ),
            _MenuTile(
              icon: LucideIcons.trash2,
              // Group owners delete the group outright; other members can
              // only leave it. Mirrors the thread's own ⋮ menu, and fixes
              // the bug where this row used to call leave for every group
              // regardless of role.
              label: (isGroup && conv.myRole != 'owner')
                  ? context.t('auto.leave_group')
                  : context.t('chat.menu.deleteChat'),
              danger: true,
              onTap: () async {
                Navigator.pop(ctx);
                final isMemberLeaving = isGroup && conv.myRole != 'owner';
                final confirmed = await _confirm(
                    context,
                    isGroup
                        ? context.t('chat.deleteGroupConfirm')
                        : context.t('chat.deleteChatConfirm'));
                if (!confirmed) return;
                final ok = isMemberLeaving
                    ? await chat.leaveConversation(conv.id)
                    : await chat.deleteConversation(conv.id);
                if (!context.mounted) return;
                if (ok) {
                  _showSnack(context, context.t('chat.chatDeleted'));
                } else {
                  _showSnack(context, context.t('chat.failed'));
                }
              },
            ),
            const SizedBox(height: DbSpace.x3),
          ],
        ),
      );
    },
  );
}

Future<bool> _confirm(BuildContext context, String message) async {
  final c = DbColors.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: c.surface,
      title: Text(context.t('common.confirm')),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(context.t('common.cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(context.t('common.confirm')),
        ),
      ],
    ),
  );
  return ok == true;
}

void _showSnack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final color = danger ? c.danger : c.text;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x5, vertical: DbSpace.x3),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: DbSpace.x4),
            Expanded(
              child: Text(label,
                  style: DbType.body.copyWith(color: color, fontSize: 15)),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Tabs row (All / Unread / Favorites / Groups / Archived)
// ═══════════════════════════════════════════════════════════════════
class _ChatTabsRow extends StatelessWidget {
  const _ChatTabsRow({
    required this.active,
    required this.onChanged,
    this.counts = const {},
  });
  final String active;
  final void Function(String) onChanged;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final tabs = <List<String>>[
      ['all', context.t('chat.tabs.all')],
      ['unread', context.t('chat.tabs.unread')],
      ['favorites', context.t('chat.tabs.favorites')],
      ['groups', context.t('chat.tabs.groups')],
      ['archived', context.t('chat.tabs.archived')],
    ];

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final key = tabs[i][0];
          final label = tabs[i][1];
          final isActive = active == key;
          final count = counts[key] ?? 0;
          return GestureDetector(
            onTap: () => onChanged(key),
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 32,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: isActive
                    ? c.primary.withValues(alpha: 0.12)
                    : Colors.transparent,
                border: Border.all(
                  color: isActive ? c.primary.withValues(alpha: 0.4) : c.border,
                ),
                borderRadius: DbRadius.rPill,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: DbType.label.copyWith(
                      color: isActive ? c.primary : c.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                  if (count > 0 && key != 'all') ...[
                    const SizedBox(width: 5),
                    Text(
                      count > 99 ? '99+' : '$count',
                      style: DbType.label.copyWith(
                        color: isActive ? c.primary : c.textFaint,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
