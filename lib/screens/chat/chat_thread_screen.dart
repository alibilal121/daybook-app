import '../../core/auth/session_token_store.dart';
import '../../core/auth/active_account.dart';
import '../../core/chat/chat_draft_keys.dart';
import 'dart:async';
import 'dart:io';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/i18n/l10n.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/upload/upload_service.dart';
import '../../models/chat.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/chat/chat_composer.dart';
import '../../widgets/chat/chat_picker_sheet.dart';
import '../../widgets/chat/message_bubble.dart';
import '../../widgets/chat/journal_wallpaper.dart';
import '../../widgets/chat/typing_indicator.dart';
import '../../widgets/db/db.dart';
import 'manage_members_screen.dart';

part 'chat_thread_display_helpers.part.dart';
part 'chat_thread_menu_widgets.part.dart';
part 'chat_thread_composer_actions.part.dart';
part 'chat_thread_message_actions.part.dart';
part 'chat_thread_conversation_menu.part.dart';
part 'chat_thread_day_grouping.part.dart';

class ChatThreadScreen extends StatefulWidget {
  const ChatThreadScreen({
    super.key,
    required this.conversationId,
    this.messageId,
  });
  final int conversationId;
  final int? messageId;

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  // Keep protected State operations inside State; helpers delegate here.
  void _updateState(VoidCallback update) => setState(update);

  final _controller = TextEditingController();
  final _scroll = ScrollController(keepScrollOffset: false);
  ChatMessage? _replyingTo;

  // Composer side-effects — see _onTextChanged.
  late final ChatProvider _chat;
  Timer? _typingTimer;
  Timer? _draftTimer;
  DateTime? _lastTypingPing;
  late final String? _draftSessionToken;
  int? _draftOwnerUserId;

  bool _uploading = false;
  double _uploadProgress = 0;

  List<PinnedMessage> _pinned = [];
  bool _pinnedOpen = false;
  // -1 so the first build (version 0) doesn't itself look like a change.
  int _lastSeenPinVersion = -1;
  // Null until the first build has seen the loaded messages once, so the
  // initial load doesn't itself count as "a new message arrived".
  int? _lastSeenMessageId;
  // The typing bubble is appended as the list's last item, but appending an
  // item to a non-reversed ListView doesn't pull the viewport down to it —
  // if you were sitting at the old bottom, the new bubble lands just past
  // the visible edge until you scroll manually. Track false→true so it can
  // be revealed the same way a new message already is.
  bool _wasTyping = false;
  bool _poppedForDeletion = false;
  // Guards against reading a `chat:conversation-deleted` false positive
  // before the conversation has even loaded once.
  bool _hasSeenConv = false;
  final Set<int> _starredIds = {};
  bool _showJump = false;

  // In-chat search
  bool _searchOpen = false;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  // Unread divider — captured before the messages were marked read.
  int? _lastReadMessageId;

  // Select mode
  bool _selectMode = false;
  final Set<int> _selectedIds = {};

  void _enterSelectMode() {
    setState(() {
      _selectMode = true;
      _selectedIds.clear();
    });
  }

  void _exitSelectMode() {
    setState(() {
      _selectMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelect(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _selectAllMessages() {
    final msgs = context
        .read<ChatProvider>()
        .messagesFor(widget.conversationId)
        .where((m) => !m.deleted)
        .map((m) => m.id)
        .toSet();
    setState(() => _selectedIds
      ..clear()
      ..addAll(msgs));
  }

  Future<void> _bulkDelete() async {
    if (_selectedIds.isEmpty) return;
    final confirmed = await _confirm(
      context.t('chat.select.delete'),
      context.t('chat.select.confirmDelete'),
      context.t('chat.select.delete'),
    );
    if (confirmed != true || !mounted) return;
    final chat = context.read<ChatProvider>();
    for (final id in _selectedIds) {
      await chat.deleteMessage(widget.conversationId, id);
    }
    if (!mounted) return;
    _exitSelectMode();
  }

  void _bulkCopy() {
    if (_selectedIds.isEmpty) return;
    final msgs = context
        .read<ChatProvider>()
        .messagesFor(widget.conversationId)
        .where((m) => _selectedIds.contains(m.id) && !m.deleted);
    final txt = msgs.map((m) => '${m.senderUsername}: ${m.body}').join('\n');
    Clipboard.setData(ClipboardData(text: txt));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.t('chat.select.copied')),
      ));
    }
  }

  Future<void> _bulkStar() async {
    if (_selectedIds.isEmpty) return;
    final chat = context.read<ChatProvider>();
    for (final id in _selectedIds) {
      await chat.starMessage(id, true);
    }
    if (!mounted) return;
    _exitSelectMode();
  }

  static const Duration _groupGap = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    _chat = context.read<ChatProvider>();
    _draftSessionToken = SessionTokenStore.instance.token;
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final chat = context.read<ChatProvider>();
      // Restore draft
      try {
        final userId = await ActiveAccount.userId();
        if (userId != null &&
            _draftSessionToken == SessionTokenStore.instance.token) {
          _draftOwnerUserId = userId;
          final prefs = await SharedPreferences.getInstance();
          final key = ChatDraftKeys.forConversation(
              userId: userId, conversationId: widget.conversationId);
          final draft = prefs.getString(key);
          if (draft != null &&
              draft.isNotEmpty &&
              mounted &&
              _draftSessionToken == SessionTokenStore.instance.token) {
            _controller.text = draft;
            _controller.selection =
                TextSelection.collapsed(offset: draft.length);
          }
        }
      } catch (_) {}
      // Capture the read marker BEFORE markRead (below) advances it, so
      // the unread-messages divider knows where to land.
      try {
        final res =
            await chat.api.get('/chat/conversations/${widget.conversationId}');
        if (mounted) {
          setState(
              () => _lastReadMessageId = res.data['lastReadMessageId'] as int?);
        }
      } catch (_) {}
      await chat.loadMessages(widget.conversationId);
      _refreshPinned();
      final msgs = chat.messagesFor(widget.conversationId);
      // Seed starred state from the server — without this, stars only
      // reflect whatever was toggled during the current session and
      // vanish the moment you leave and reopen the thread.
      if (mounted) {
        setState(() {
          _starredIds
            ..clear()
            ..addAll(msgs.where((m) => m.starredAt != null).map((m) => m.id));
        });
      }
      if (msgs.isNotEmpty) {
        chat.markRead(widget.conversationId, msgs.last.id);
      }
    });
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    // VoiceService wraps one process-wide recorder singleton (see
    // core/audio/voice_service.dart) — it must never be torn down from a
    // single screen's dispose(). Calling VoiceService.dispose() here used
    // to permanently kill that shared platform recorder the moment you
    // left any thread, so the next recording attempt anywhere in the app
    // failed with "Recorder has not yet been created or has already been
    // disposed." ChatComposer already discards an in-progress recording
    // via VoiceService.cancel() in its own dispose() when this screen
    // closes mid-recording — that's the correct, narrowly-scoped cleanup.
    // Leaving mid-sentence: send the pending "stopped typing" instead of
    // just cancelling it (which strands the indicator on the other side),
    // and flush a draft still waiting out its debounce. The emit goes out
    // on a microtask so the provider isn't poked mid-teardown.
    _typingTimer?.cancel();
    if (_lastTypingPing != null) {
      final chat = _chat;
      final id = widget.conversationId;
      scheduleMicrotask(() => chat.emitTyping(id, false));
    }
    if (_draftTimer?.isActive ?? false) {
      _draftTimer!.cancel();
      _persistDraft(_controller.text);
    }
    _controller.dispose();
    _searchController.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Consumer<ChatProvider>(
      builder: (context, chat, _) {
        final conv = chat.conversationById(widget.conversationId);
        if (conv != null) {
          _hasSeenConv = true;
        } else if (_hasSeenConv && !_poppedForDeletion) {
          // The conversation we were viewing just vanished from the
          // provider's list — the only way that happens mid-session is the
          // `chat:conversation-deleted` handler removing it. Pop back
          // rather than leave the user staring at a thread for a chat that
          // no longer exists.
          _poppedForDeletion = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(context.t('chat.notFound')),
            ));
          });
        }
        // A `chat:pin` event bumped the version for this conversation —
        // re-fetch the pinned strip so a pin/unpin from another
        // participant (or another of my own devices) shows up live.
        final pinVersion = chat.pinVersion(widget.conversationId);
        if (_lastSeenPinVersion == -1) {
          _lastSeenPinVersion = pinVersion;
        } else if (pinVersion != _lastSeenPinVersion) {
          _lastSeenPinVersion = pinVersion;
          WidgetsBinding.instance.addPostFrameCallback((_) => _refreshPinned());
        }
        final messages = chat.messagesFor(widget.conversationId);
        // reversedListApplied — follow incoming only when the user was
        // already at the latest edge (offset 0 in a reversed list).
        final wasAtLatest =
            !_scroll.hasClients || _scroll.position.pixels <= 80;
        if (messages.isNotEmpty) {
          final newest = messages.last;
          final newestId = newest.id;
          if (_lastSeenMessageId == null) {
            _lastSeenMessageId = newestId;
          } else if (newestId != _lastSeenMessageId) {
            _lastSeenMessageId = newestId;
            if (wasAtLatest) _scrollToBottom();
            // A message arriving live while the thread is already open was
            // never marked read here — only the initial mount did that.
            // Leaving and reopening the thread "fixed" it only because
            // that re-runs the mount-time markRead — the same gap this
            // closes for every message, not just the one at reopen time.
            if (!newest.isMe) chat.markRead(widget.conversationId, newestId);
          }
        }
        final typing = chat.typingFor(widget.conversationId);
        final name = conv?.displayName(myId: chat.myUserId) ?? 'Chat';
        final isGroup = conv?.isGroup ?? false;
        final isTyping = typing.isNotEmpty;
        if (isTyping && !_wasTyping) {
          // Only pull the view down if you were already near the bottom —
          // someone scrolled up reading older messages shouldn't get
          // yanked down just because the other person started typing.
          final atBottom = !_scroll.hasClients || _scroll.position.pixels <= 80;
          if (atBottom) _scrollToBottom();
        }
        _wasTyping = isTyping;
        final otherParticipantIds = (conv?.participants ?? const [])
            .where((p) => p.id != chat.myUserId)
            .map((p) => p.id)
            .toList();

        final grouped = <String, List<ChatMessage>>{};
        for (final m in messages) {
          final key = _dayLabel(m.createdAt);
          grouped.putIfAbsent(key, () => []).add(m);
        }
        final dayKeys = grouped.keys.toList();
        // reversedListApplied — reverse:true keeps the newest day at the
        // bottom while preserving chronological order inside each day's Column.
        final displayDayKeys = dayKeys.reversed.toList();

        return Scaffold(
          backgroundColor: c.bg,
          resizeToAvoidBottomInset: true,
          appBar: _selectMode
              ? AppBar(
                  backgroundColor: c.surface,
                  elevation: 0,
                  leading: IconButton(
                    icon: Icon(LucideIcons.x, color: c.text),
                    onPressed: _exitSelectMode,
                  ),
                  title: Text(
                    _selectedIds.isEmpty
                        ? context.t('chat.select.none')
                        : '${_selectedIds.length} ${context.t('chat.select.selected')}',
                    style: DbType.titleLg.copyWith(color: c.text),
                  ),
                  actions: [
                    IconButton(
                      icon: Icon(LucideIcons.checkSquare, color: c.text),
                      tooltip: context.t('chat.select.all'),
                      onPressed: _selectAllMessages,
                    ),
                    IconButton(
                      icon: Icon(LucideIcons.copy, color: c.text),
                      tooltip: context.t('chat.select.copy'),
                      onPressed: _selectedIds.isEmpty ? null : _bulkCopy,
                    ),
                    IconButton(
                      icon: Icon(LucideIcons.star, color: c.text),
                      tooltip: context.t('chat.select.star'),
                      onPressed: _selectedIds.isEmpty ? null : _bulkStar,
                    ),
                    IconButton(
                      icon: Icon(LucideIcons.trash2, color: c.danger),
                      tooltip: context.t('chat.select.delete'),
                      onPressed: _selectedIds.isEmpty ? null : _bulkDelete,
                    ),
                  ],
                )
              : AppBar(
                  toolbarHeight: 56,
                  backgroundColor: c.surface,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  titleSpacing: 0,
                  bottom: _searchOpen
                      ? PreferredSize(
                          preferredSize: const Size.fromHeight(56),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: DbSpace.x3, vertical: DbSpace.x2),
                            decoration: BoxDecoration(
                              color: c.surface,
                              border:
                                  Border(bottom: BorderSide(color: c.border)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: c.surfaceAlt,
                                      borderRadius: DbRadius.rPill,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: DbSpace.x4),
                                    child: TextField(
                                      controller: _searchController,
                                      autofocus: true,
                                      onChanged: (v) =>
                                          setState(() => _searchQuery = v),
                                      style:
                                          DbType.body.copyWith(color: c.text),
                                      decoration: InputDecoration(
                                        hintText: context
                                            .t('chat.inChatSearchPlaceholder'),
                                        hintStyle: DbType.body
                                            .copyWith(color: c.textFaint),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                vertical: DbSpace.x3),
                                      ),
                                    ),
                                  ),
                                ),
                                if (_searchQuery.trim().isNotEmpty) ...[
                                  const SizedBox(width: DbSpace.x2),
                                  Text(
                                    '${messages.where((m) => !m.deleted && m.body.toLowerCase().contains(_searchQuery.trim().toLowerCase())).length}',
                                    style: DbType.label
                                        .copyWith(color: c.textMuted),
                                  ),
                                ],
                                const SizedBox(width: DbSpace.x2),
                                TextButton(
                                  onPressed: () => setState(() {
                                    _searchOpen = false;
                                    _searchQuery = '';
                                    _searchController.clear();
                                  }),
                                  child: Text(
                                    context.t('common.cancel'),
                                    style:
                                        DbType.label.copyWith(color: c.primary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      // App-wide elevation is 0, so without this the header
                      // has nothing separating it from the wallpaper once
                      // the thread scrolls under it.
                      : PreferredSize(
                          preferredSize: const Size.fromHeight(1),
                          child: Container(height: 1, color: c.border),
                        ),
                  title: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: conv == null
                        ? null
                        : () => Navigator.pushNamed(
                              context,
                              '/chat/info',
                              arguments: {'chatId': conv.id},
                            ),
                    child: Row(
                      children: [
                        ChatAvatar(
                          name: name,
                          isGroup: isGroup,
                          avatarUrl: conv?.avatar,
                          size: 40,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.title.copyWith(
                                  color: c.text,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              _buildStatusLine(c, conv, chat, isGroup),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints.tightFor(width: 40, height: 40),
                      icon: const Icon(LucideIcons.search, size: 22),
                      onPressed: () =>
                          setState(() => _searchOpen = !_searchOpen),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints.tightFor(width: 40, height: 40),
                      icon: const Icon(LucideIcons.moreVertical, size: 22),
                      onPressed: () => _showConversationMenu(conv),
                    ),
                  ],
                ),
          body: JournalWallpaper(
            child: Column(
              children: [
                if (_pinned.isNotEmpty) _buildPinnedCard(c),
                Expanded(
                  // The jump pill is anchored to the list, not a fixed
                  // offset from the screen bottom, so it clears the
                  // composer however tall that grows (reply quote,
                  // multi-line input, keyboard).
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: AnimatedSwitcher(
                          duration: DbMotion.base,
                          switchInCurve: DbMotion.easeOut,
                          switchOutCurve: DbMotion.easeIn,
                          child: chat.loadingThread && messages.isEmpty
                              ? const Padding(
                                  key: ValueKey('loading'),
                                  padding: EdgeInsets.all(DbSpace.x5),
                                  child:
                                      DbListSkeleton(rows: 6, showAvatar: true),
                                )
                              : messages.isEmpty
                                  ? DbEmptyState(
                                      key: const ValueKey('empty'),
                                      icon: LucideIcons.hand,
                                      title: context.t('chat.sayHello'),
                                      body:
                                          'Send the first message to start the chat.',
                                    )
                                  : ListView.builder(
                                      key: const ValueKey('list'),
                                      controller: _scroll,
                                      // reversedListApplied — anchor to the
                                      // latest-message edge; keyboard resize
                                      // keeps the newest message pinned.
                                      reverse: true,
                                      keyboardDismissBehavior:
                                          ScrollViewKeyboardDismissBehavior
                                              .onDrag,
                                      padding: const EdgeInsets.fromLTRB(
                                        DbSpace.x3, // 12  horizontal
                                        DbSpace.x2, //  8  top
                                        DbSpace.x3, // 12  horizontal
                                        DbSpace.x4, // 16  bottom
                                      ),
                                      itemCount: displayDayKeys.length +
                                          (isTyping ? 1 : 0),
                                      itemBuilder: (context, idx) {
                                        if (isTyping && idx == 0) {
                                          // reversedListApplied — index 0 is
                                          // physically closest to the latest
                                          // messages, so the typing bubble
                                          // belongs here.
                                          return const TypingIndicatorBubble();
                                        }
                                        final dayIndex =
                                            idx - (isTyping ? 1 : 0);
                                        final dayKey = displayDayKeys[dayIndex];
                                        final dayMsgs = grouped[dayKey]!;
                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            _buildDayDivider(c, dayKey),
                                            ...dayMsgs
                                                .asMap()
                                                .entries
                                                .map((entry) {
                                              final i = entry.key;
                                              final m = entry.value;
                                              final prev =
                                                  i > 0 ? dayMsgs[i - 1] : null;
                                              final next =
                                                  i < dayMsgs.length - 1
                                                      ? dayMsgs[i + 1]
                                                      : null;
                                              final isFirst = prev == null ||
                                                  !_sameRun(prev, m) ||
                                                  prev.deleted != m.deleted;
                                              final isLast = next == null ||
                                                  !_sameRun(m, next) ||
                                                  next.deleted != m.deleted;
                                              final showSenderLabel =
                                                  isGroup && !m.isMe && isFirst;
                                              final showGroupAvatar =
                                                  isGroup && !m.isMe && isLast;

                                              String? senderAvatar;
                                              if (showGroupAvatar) {
                                                for (final p
                                                    in conv?.participants ??
                                                        const []) {
                                                  if (p.id == m.senderId) {
                                                    senderAvatar = p.avatar;
                                                    break;
                                                  }
                                                }
                                              }

                                              final isFirstAfterRead =
                                                  _lastReadMessageId != null &&
                                                      m.id >
                                                          _lastReadMessageId! &&
                                                      (i == 0 ||
                                                          dayMsgs[i - 1].id <=
                                                              _lastReadMessageId!);

                                              return Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (isFirstAfterRead)
                                                    Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          vertical: DbSpace.x4),
                                                      // Same pill language as the
                                                      // day divider, tinted
                                                      // primary, with the lines
                                                      // fading toward each edge.
                                                      child: Row(
                                                        children: [
                                                          Expanded(
                                                            child: Container(
                                                              height: 1,
                                                              decoration:
                                                                  BoxDecoration(
                                                                gradient:
                                                                    LinearGradient(
                                                                  colors: [
                                                                    c.primary.withValues(
                                                                        alpha:
                                                                            0),
                                                                    c.primary.withValues(
                                                                        alpha:
                                                                            0.35),
                                                                  ],
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          Container(
                                                            margin:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                                    horizontal:
                                                                        DbSpace
                                                                            .x2),
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                                    horizontal:
                                                                        DbSpace
                                                                            .x3,
                                                                    vertical:
                                                                        5),
                                                            decoration:
                                                                BoxDecoration(
                                                              color: c
                                                                  .primarySubtle,
                                                              borderRadius:
                                                                  DbRadius
                                                                      .rPill,
                                                            ),
                                                            child: Text(
                                                              context.t(
                                                                  'chat.unreadMessages'),
                                                              style: DbType
                                                                  .label
                                                                  .copyWith(
                                                                color:
                                                                    c.primary,
                                                                fontSize: 10.5,
                                                                letterSpacing:
                                                                    0,
                                                              ),
                                                            ),
                                                          ),
                                                          Expanded(
                                                            child: Container(
                                                              height: 1,
                                                              decoration:
                                                                  BoxDecoration(
                                                                gradient:
                                                                    LinearGradient(
                                                                  colors: [
                                                                    c.primary.withValues(
                                                                        alpha:
                                                                            0.35),
                                                                    c.primary.withValues(
                                                                        alpha:
                                                                            0),
                                                                  ],
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  MessageBubble(
                                                    message: m,
                                                    currentUserId:
                                                        chat.myUserId,
                                                    selectMode: _selectMode,
                                                    selected: _selectedIds
                                                        .contains(m.id),
                                                    onToggleSelect: () =>
                                                        _toggleSelect(m.id),
                                                    showSender: showSenderLabel,
                                                    isGroupChat: isGroup,
                                                    showAvatar: showGroupAvatar,
                                                    avatarUrl: senderAvatar,
                                                    isFirstInGroup: isFirst,
                                                    isLastInGroup: isLast,
                                                    onSelect: () {
                                                      _enterSelectMode();
                                                      _toggleSelect(m.id);
                                                    },
                                                    onReply: () => setState(
                                                        () => _replyingTo = m),
                                                    onDelete: () =>
                                                        _deleteMessage(m),
                                                    onReact: (emoji) {
                                                      // The server enforces one reaction per
                                                      // user (tap-to-toggle/replace) and
                                                      // broadcasts the authoritative map back
                                                      // over `chat:reaction`, which the
                                                      // provider already applies live — no
                                                      // need to re-fetch the whole thread.
                                                      context
                                                          .read<ChatProvider>()
                                                          .sendReaction(
                                                              m.id, emoji);
                                                    },
                                                    onForward: () =>
                                                        _forwardMessage(m),
                                                    onPin: () => _pinMessage(m),
                                                    onStar: () =>
                                                        _starMessage(m),
                                                    onRetry: m.isFailed
                                                        ? () => context
                                                            .read<
                                                                ChatProvider>()
                                                            .retryPending(widget
                                                                .conversationId)
                                                        : null,
                                                    isStarred: _starredIds
                                                        .contains(m.id),
                                                    highlightQuery: _searchQuery
                                                            .trim()
                                                            .isEmpty
                                                        ? null
                                                        : _searchQuery.trim(),
                                                    otherParticipantIds:
                                                        otherParticipantIds,
                                                  ),
                                                ],
                                              );
                                            }),
                                          ],
                                        );
                                      },
                                    ),
                        ),
                      ),
                      if (_showJump)
                        PositionedDirectional(
                          start: 0,
                          end: 0,
                          bottom: DbSpace.x3,
                          child: _buildJumpToBottom(c),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // reversedListApplied — keep the composer outside the scrolling
          // message viewport. Scaffold moves it above the keyboard and
          // shrinks the body; the reversed list then stays pinned.
          bottomNavigationBar: !_selectMode
              ? AnimatedPadding(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  child: ChatComposer(
                    controller: _controller,
                    onChanged: _onTextChanged,
                    onSend: _send,
                    onAttach: _showAttachSheet,
                    onVoiceRecorded: (path) =>
                        _uploadAndSend(path, kind: 'audio'),
                    replyingTo: _replyingTo,
                    onCancelReply: () => setState(() => _replyingTo = null),
                    busy: _uploading,
                    progress: _uploadProgress,
                  ),
                )
              : null,
        );
      },
    );
  }
}
