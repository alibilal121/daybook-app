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

import '../../core/config/app_config.dart';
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
  final _controller = TextEditingController();
  final _scroll = ScrollController(keepScrollOffset: false);
  ChatMessage? _replyingTo;

  // Composer side-effects — see _onTextChanged.
  late final ChatProvider _chat;
  Timer? _typingTimer;
  Timer? _draftTimer;
  DateTime? _lastTypingPing;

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
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final chat = context.read<ChatProvider>();
      // Restore draft
      try {
        final prefs = await SharedPreferences.getInstance();
        final draft = prefs.getString('chat_draft_${widget.conversationId}');
        if (draft != null && draft.isNotEmpty && mounted) {
          _controller.text = draft;
          _controller.selection = TextSelection.collapsed(offset: draft.length);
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

  Future<void> _refreshPinned() async {
    final chat = context.read<ChatProvider>();
    final list = await chat.loadPinned(widget.conversationId);
    if (mounted) setState(() => _pinned = list);
  }

  // reversedListApplied — in a reversed chat list, offset 0 is the
  // latest-message edge. Opening a conversation does not need a post-frame
  // jump, and resizing for the keyboard keeps the latest messages anchored.
  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      if (animate) {
        _scroll.animateTo(
          0,
          duration: DbMotion.base,
          curve: DbMotion.easeOut,
        );
      } else {
        _scroll.jumpTo(0);
      }
    });
  }

  // ── Composer side-effects ─────────────────────────
  // The composer repaints itself as you type, so nothing here calls
  // setState — the thread no longer rebuilds on every keystroke.
  void _onTextChanged(String text) {
    // Drafts: persist once typing pauses, not on every keystroke.
    _draftTimer?.cancel();
    _draftTimer = Timer(
      const Duration(milliseconds: 400),
      () => _persistDraft(_controller.text),
    );

    // Typing signal: refresh "typing" at most every 2s while the burst
    // lasts (instead of one socket emit per keystroke), and say "stopped"
    // as soon as it ends or the field is emptied.
    if (text.trim().isEmpty) {
      _stopTyping();
      return;
    }
    final now = DateTime.now();
    final last = _lastTypingPing;
    if (last == null || now.difference(last) >= const Duration(seconds: 2)) {
      _lastTypingPing = now;
      _chat.emitTyping(widget.conversationId, true);
    }
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(milliseconds: 1500), _stopTyping);
  }

  void _stopTyping() {
    _typingTimer?.cancel();
    if (_lastTypingPing == null) return;
    _lastTypingPing = null;
    _chat.emitTyping(widget.conversationId, false);
  }

  void _persistDraft(String text) {
    final key = 'chat_draft_${widget.conversationId}';
    SharedPreferences.getInstance().then((prefs) {
      if (text.trim().isEmpty) {
        prefs.remove(key);
      } else {
        prefs.setString(key, text);
      }
    }).catchError((_) {});
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final chat = context.read<ChatProvider>();
    _controller.clear();
    _stopTyping();
    _draftTimer?.cancel();
    final replyId = _replyingTo?.id;
    setState(() => _replyingTo = null);
    await chat.sendMessage(widget.conversationId, text, replyToId: replyId);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('chat_draft_${widget.conversationId}');
    } catch (_) {}
    _scrollToBottom();
  }

  // ── Attachments ──────────────────────────────────
  void _showAttachSheet() {
    final c = DbColors.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: c.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18.0)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              DbSpace.x5, DbSpace.x1, DbSpace.x5, DbSpace.x6),
          child: Row(
            children: [
              Expanded(
                child: _AttachOption(
                  icon: LucideIcons.image,
                  label: context.t('auto.photo'),
                  palette: c,
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage();
                  },
                ),
              ),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                child: _AttachOption(
                  icon: LucideIcons.video,
                  label: context.t('auto.video'),
                  palette: c,
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickVideo();
                  },
                ),
              ),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                child: _AttachOption(
                  icon: LucideIcons.fileText,
                  label: context.t('auto.document'),
                  palette: c,
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickFile();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final x = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (x == null) return;
      await _uploadAndSend(x.path, kind: 'image');
    } catch (e) {
      if (mounted) _snack('Pick failed: $e');
    }
  }

  Future<void> _pickVideo() async {
    try {
      final picker = ImagePicker();
      final x = await picker.pickVideo(source: ImageSource.gallery);
      if (x == null) return;
      await _uploadAndSend(x.path, kind: 'video');
    } catch (e) {
      if (mounted) _snack('Pick failed: $e');
    }
  }

  Future<void> _pickFile() async {
    try {
      // file_picker 13.x dropped the `FilePicker.platform` singleton in
      // favor of static methods, and added a single-file `pickFile()` that
      // matches this call site's intent directly (no more unwrapping a
      // `FilePickerResult.files` list for one entry).
      final file = await FilePicker.pickFile();
      final path = file?.path;
      if (path == null) return;
      await _uploadAndSend(path, kind: 'file');
    } catch (e) {
      if (mounted) _snack('Pick failed: $e');
    }
  }

  // Attachments aren't part of the offline pending-send queue the way text
  // messages are (see ChatProvider.sendMessage/_attemptSend) — there's no
  // local byte-queue for media, only for the JSON message row. Failing
  // fast with a clear reason here is better than letting the upload throw
  // a raw SocketException a few seconds later.
  Future<void> _uploadAndSend(String path, {required String kind}) async {
    if (!context.read<ConnectivityService>().isOnline) {
      _snack(
          "You're offline — ${_kindLabel(kind)} can't be sent until you're back online.");
      return;
    }
    setState(() {
      _uploading = true;
      _uploadProgress = 0;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AppConfig.tokenKey) ?? '';
      if (token.isEmpty) throw Exception('Not signed in');

      final res = await UploadService.upload(
        path: path,
        token: token,
        onProgress: (sent, total) {
          if (total > 0 && mounted) {
            setState(() => _uploadProgress = sent / total);
          }
        },
      );

      if (!res.ok || res.url == null) {
        throw Exception(res.error ?? 'Upload failed');
      }
      if (!mounted) return;

      final chat = context.read<ChatProvider>();
      await chat.sendMessage(
        widget.conversationId,
        '',
        attachmentUrl: res.url,
        attachmentType: kind,
      );
      _scrollToBottom();
    } catch (e) {
      if (mounted) _snack('Upload failed: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final atBottom = _scroll.position.pixels <= 80;
    final shouldShow = !atBottom;
    if (shouldShow != _showJump && mounted) {
      setState(() => _showJump = shouldShow);
    }
  }

  Future<bool?> _confirm(String title, String body, String action) {
    final c = DbColors.of(context);
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.0)),
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.t('common.cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: c.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String _kindLabel(String kind) {
    switch (kind) {
      case 'image':
        return context.t('auto.photos');
      case 'video':
        return context.t('auto.videos');
      case 'audio':
        return context.t('auto.voice_messages');
      default:
        return context.t('auto.files');
    }
  }

  // ── Message actions ──────────────────────────────
  Future<void> _forwardMessage(ChatMessage msg) async {
    final target = await showChatPicker(context);
    if (target == null || !mounted) return;
    final chat = context.read<ChatProvider>();
    await chat.sendMessage(
      target.id,
      msg.body,
      attachmentUrl: msg.attachmentUrl,
      attachmentType: msg.attachmentType,
      metadata: msg.metadata,
    );
    if (mounted) _snack(context.t('auto.forwarded'));
  }

  Future<void> _pinMessage(ChatMessage msg) async {
    final chat = context.read<ChatProvider>();
    final isPinned = _pinned.any((p) => p.id == msg.id);
    final ok = await chat.pinMessage(widget.conversationId, msg.id, !isPinned);
    if (!ok) {
      if (mounted) _snack(context.t('auto.pin_failed'));
      return;
    }
    if (mounted) {
      _snack(isPinned
          ? context.t('chat.messageUnpinned')
          : context.t('chat.pinned'));
    }
    await _refreshPinned();
  }

  Future<void> _starMessage(ChatMessage msg) async {
    final chat = context.read<ChatProvider>();
    final isStarred = _starredIds.contains(msg.id);
    final ok = await chat.starMessage(msg.id, !isStarred);
    if (!ok) {
      if (mounted) _snack(context.t('auto.star_failed'));
      return;
    }
    setState(() {
      if (isStarred) {
        _starredIds.remove(msg.id);
      } else {
        _starredIds.add(msg.id);
      }
    });
    if (mounted) _snack(isStarred ? 'Unstarred' : 'Starred');
  }

  Future<void> _deleteMessage(ChatMessage msg) async {
    final c = DbColors.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.0)),
        title: Text(context.t('chat.deleteMessage')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.t('common.cancel'))),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c.danger),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.t('chat.delete'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final chat = context.read<ChatProvider>();
    await chat.deleteMessage(widget.conversationId, msg.id);
  }

  // ── Conversation menu ────────────────────────────
  void _showConversationMenu(Conversation? conv) {
    if (conv == null) return;
    final c = DbColors.of(context);
    final isGroup = conv.isGroup;
    final isOwner = conv.myRole == 'owner';
    final isAdmin = conv.myRole == 'admin' || isOwner;

    showModalBottomSheet(
      context: context,
      backgroundColor: c.surface,
      showDragHandle: true,
      // This menu's row count varies a lot with role/conversation type (up
      // to ~11 rows for a group owner) — without isScrollControlled + a
      // height cap, a plain non-scrolling Column here overflows past the
      // bottom of the screen on anything but a tall phone, showing
      // Flutter's yellow/black hazard-stripe render error.
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18.0)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Contact info ──
                _MenuRow(
                  icon: LucideIcons.info,
                  label: context.t('chat.menu.contactInfo'),
                  palette: c,
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamed(
                      context,
                      '/chat/info',
                      arguments: {'chatId': conv.id},
                    );
                  },
                ),
                // ── Search in chat ── (opens the same search bar as the
                // AppBar's search icon; this is just a second way to reach it)
                _MenuRow(
                  icon: LucideIcons.search,
                  label: context.t('chat.menu.search'),
                  palette: c,
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => _searchOpen = true);
                  },
                ),
                // ── Select messages ──
                _MenuRow(
                  icon: LucideIcons.checkSquare,
                  label: context.t('chat.menu.selectMessages'),
                  palette: c,
                  onTap: () {
                    Navigator.pop(ctx);
                    _enterSelectMode();
                  },
                ),
                // ── Mute / unmute ──
                _MenuRow(
                  icon: conv.muted ? LucideIcons.bellRing : LucideIcons.bellOff,
                  label: conv.muted
                      ? context.t('chat.menu.unmute')
                      : context.t('chat.menu.muteNotifications'),
                  palette: c,
                  onTap: () async {
                    final chat = context.read<ChatProvider>();
                    if (conv.muted) {
                      Navigator.pop(ctx);
                      await chat.muteConversation(conv.id, false);
                      if (mounted) {
                        _snack(context.t('chat.conversationUnmuted'));
                      }
                    } else {
                      // Show duration submenu
                      Navigator.pop(ctx);
                      await showModalBottomSheet<void>(
                        context: context,
                        backgroundColor: c.surface,
                        showDragHandle: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(18.0)),
                        ),
                        builder: (subCtx) => SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _MenuRow(
                                icon: LucideIcons.clock,
                                label: context.t('chat.menu.mute8h'),
                                palette: c,
                                onTap: () async {
                                  Navigator.pop(subCtx);
                                  await chat.muteConversation(conv.id, true,
                                      duration: '8h');
                                  if (mounted) {
                                    _snack(context.t('chat.conversationMuted'));
                                  }
                                },
                              ),
                              _MenuRow(
                                icon: LucideIcons.calendar,
                                label: context.t('chat.menu.mute1w'),
                                palette: c,
                                onTap: () async {
                                  Navigator.pop(subCtx);
                                  await chat.muteConversation(conv.id, true,
                                      duration: '1w');
                                  if (mounted) {
                                    _snack(context.t('chat.conversationMuted'));
                                  }
                                },
                              ),
                              _MenuRow(
                                icon: LucideIcons.bellOff,
                                label: context.t('chat.menu.muteAlways'),
                                palette: c,
                                onTap: () async {
                                  Navigator.pop(subCtx);
                                  await chat.muteConversation(conv.id, true,
                                      duration: 'always');
                                  if (mounted) {
                                    _snack(context.t('chat.conversationMuted'));
                                  }
                                },
                              ),
                              const SizedBox(height: DbSpace.x2),
                            ],
                          ),
                        ),
                      );
                    }
                  },
                ),
                // ── Favorite ──
                _MenuRow(
                  icon: LucideIcons.star,
                  label: conv.isFavorite
                      ? context.t('chat.menu.removeFavorite')
                      : context.t('chat.menu.addFavorite'),
                  palette: c,
                  onTap: () async {
                    Navigator.pop(ctx);
                    final chat = context.read<ChatProvider>();
                    final wasFavorite = conv.isFavorite;
                    final ok =
                        await chat.favoriteConversation(conv.id, !wasFavorite);
                    if (ok && mounted) {
                      _snack(wasFavorite
                          ? context.t('chat.menu.removedFavorite')
                          : context.t('chat.menu.addedFavorite'));
                    }
                  },
                ),
                // ── Export chat ──
                _MenuRow(
                  icon: LucideIcons.download,
                  label: context.t('chat.menu.exportChat'),
                  palette: c,
                  onTap: () async {
                    Navigator.pop(ctx);
                    final chat = context.read<ChatProvider>();
                    try {
                      final res = await chat.api.get(
                          '/chat/conversations/${conv.id}/export',
                          queryParams: {
                            '_': DateTime.now().millisecondsSinceEpoch
                          });
                      // Save to file
                      final dir = await getApplicationDocumentsDirectory();
                      final fname =
                          'chat-${conv.id}-${DateTime.now().toIso8601String().substring(0, 10)}.txt';
                      final file = File('${dir.path}/$fname');
                      final body = res.data is String
                          ? res.data as String
                          : res.data.toString();
                      await file.writeAsString(body);
                      if (mounted) {
                        _snack('${context.t('chat.menu.exportDone')}: $fname');
                      }
                    } catch (e) {
                      if (mounted) _snack(context.t('chat.failed'));
                    }
                  },
                ),
                if (isGroup && isAdmin)
                  _MenuRow(
                    icon: LucideIcons.pencil,
                    label: context.t('auto.rename_group'),
                    palette: c,
                    onTap: () {
                      Navigator.pop(ctx);
                      _renameGroup(conv);
                    },
                  ),
                if (isGroup)
                  _MenuRow(
                    icon: LucideIcons.users,
                    label: context.t('auto.manage_members'),
                    palette: c,
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ManageMembersScreen(conversationId: conv.id),
                        ),
                      ).then((_) => _refreshPinned());
                    },
                  ),
                if (isGroup && !isOwner)
                  _MenuRow(
                    icon: LucideIcons.logOut,
                    label: context.t('auto.leave_group'),
                    destructive: true,
                    palette: c,
                    onTap: () async {
                      Navigator.pop(ctx);
                      final confirmed = await _confirm(
                        context.t('auto.leave_group_2'),
                        context.t(
                            'auto.you_will_stop_receiving_messages_from_this_group'),
                        context.t('auto.leave'),
                      );
                      if (confirmed != true || !mounted) return;
                      final chat = context.read<ChatProvider>();
                      final ok = await chat.leaveConversation(conv.id);
                      if (ok && mounted) Navigator.pop(context);
                    },
                  ),
                if (isGroup && isOwner)
                  _MenuRow(
                    icon: LucideIcons.trash2,
                    label: context.t('auto.delete_group'),
                    destructive: true,
                    palette: c,
                    onTap: () async {
                      Navigator.pop(ctx);
                      final confirmed = await _confirm(
                        context.t('auto.delete_group_2'),
                        context.t(
                            'auto.this_deletes_the_group_for_everyone_this_cannot_be_undone'),
                        context.t('auto.delete'),
                      );
                      if (confirmed != true || !mounted) return;
                      final chat = context.read<ChatProvider>();
                      final ok = await chat.deleteConversation(conv.id);
                      if (ok && mounted) Navigator.pop(context);
                    },
                  ),
                // ── Block (direct only) ──
                if (!isGroup)
                  _MenuRow(
                    icon: LucideIcons.ban,
                    label: context.t('chat.menu.block'),
                    destructive: true,
                    palette: c,
                    onTap: () async {
                      Navigator.pop(ctx);
                      final me = context.read<ChatProvider>().myUserId;
                      final other = conv.otherParticipant(myId: me);
                      if (other == null) return;
                      final confirmed = await _confirm(
                        context.t('chat.menu.block'),
                        context.t('chat.menu.blockConfirm'),
                        context.t('chat.menu.block'),
                      );
                      if (confirmed != true || !mounted) return;
                      final chat = context.read<ChatProvider>();
                      final ok = await chat.blockUser(other.id);
                      if (ok && mounted) {
                        _snack(context.t('chat.menu.blockedUser'));
                      }
                    },
                  ),
                // ── Report ──
                _MenuRow(
                  icon: LucideIcons.flag,
                  label: context.t('chat.menu.report'),
                  palette: c,
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirmed = await _confirm(
                      context.t('chat.menu.report'),
                      context.t('chat.menu.reportConfirm'),
                      context.t('chat.menu.report'),
                    );
                    if (confirmed != true || !mounted) return;
                    final chat = context.read<ChatProvider>();
                    final ok = await chat.reportConversation(conv.id);
                    if (ok && mounted) _snack(context.t('chat.menu.reported'));
                  },
                ),
                // ── Clear chat ──
                _MenuRow(
                  icon: LucideIcons.eraser,
                  label: context.t('chat.menu.clearChat'),
                  destructive: true,
                  palette: c,
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirmed = await _confirm(
                      context.t('chat.menu.clearChat'),
                      context.t('chat.menu.clearedConfirm'),
                      context.t('chat.menu.clearChat'),
                    );
                    if (confirmed != true || !mounted) return;
                    final chat = context.read<ChatProvider>();
                    final ok = await chat.clearConversation(conv.id);
                    if (ok && mounted) {
                      _snack(context.t('chat.menu.clearedChat'));
                    }
                  },
                ),
                if (!isGroup)
                  _MenuRow(
                    icon: LucideIcons.trash2,
                    label: context.t('auto.delete_chat'),
                    destructive: true,
                    palette: c,
                    onTap: () async {
                      Navigator.pop(ctx);
                      final chat = context.read<ChatProvider>();
                      final ok = await chat.deleteConversation(conv.id);
                      if (ok && mounted) Navigator.pop(context);
                    },
                  ),
                const SizedBox(height: DbSpace.x1),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _renameGroup(Conversation conv) async {
    final ctrl = TextEditingController(text: conv.title ?? '');
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.0)),
        title: Text(context.t('auto.rename_group')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 80,
          decoration: InputDecoration(hintText: context.t('chat.groupName')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.t('common.cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: Text(context.t('common.save'))),
        ],
      ),
    );
    ctrl.dispose();
    if (newTitle == null || newTitle.isEmpty || !mounted) return;
    final chat = context.read<ChatProvider>();
    final ok = await chat.renameGroup(conv.id, newTitle);
    if (ok && mounted) _snack(context.t('auto.renamed'));
  }

  // ── Day grouping ─────────────────────────────────
  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return context.t('page.today');
    if (diff == 1) return context.t('auto.yesterday');
    if (diff < 7) {
      const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return names[d.weekday - 1];
    }
    return '${d.day}/${d.month}/${d.year}';
  }

  /// Same sender, close together in time → one visual run.
  bool _sameRun(ChatMessage a, ChatMessage b) {
    return a.senderId == b.senderId &&
        b.createdAt.difference(a.createdAt) < _groupGap;
  }

  // ═══════════════════════════════════════════════════════════════════
  //  Header status line — group member count, or online/last-seen for a
  //  direct chat. `DbType.caption` (not `.label`, which is built for
  //  tracked all-caps chip text) so "Online"/"Last seen…" reads as a
  //  normal status line instead of oddly wide-tracked chip text.
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildStatusLine(
    DbColors c,
    Conversation? conv,
    ChatProvider chat,
    bool isGroup,
  ) {
    final style = DbType.caption.copyWith(fontSize: 13);
    if (isGroup) {
      return Text(
        context.t('chat.members', {'n': '${conv?.participants.length ?? 0}'}),
        style: style.copyWith(color: c.textMuted),
      );
    }
    final other = conv?.otherParticipant(myId: chat.myUserId);
    if (other != null && chat.isUserOnline(other.id)) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(context.t('chat.online'),
              style: style.copyWith(color: c.primary)),
        ],
      );
    }
    final ls = other?.lastSeen;
    final String text;
    if (ls == null) {
      text = context.t('chat.offline');
    } else {
      final d = DateTime.now().difference(ls);
      if (d.inMinutes < 1) {
        text = context.t('chat.lastSeenJustNow');
      } else if (d.inMinutes < 60) {
        text = context.t('chat.lastSeenMin', {'n': '${d.inMinutes}'});
      } else if (d.inHours < 24) {
        text = context.t('chat.lastSeenHour', {'n': '${d.inHours}'});
      } else {
        text = '${context.t('chat.lastSeenPrefix')}${ls.day}/${ls.month}';
      }
    }
    return Text(text, style: style.copyWith(color: c.textMuted));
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

  // ═══════════════════════════════════════════════════════════════════
  //  Pinned messages
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildPinnedCard(DbColors c) {
    return Container(
      decoration: BoxDecoration(
        color: c.primarySubtle,
        border:
            Border(bottom: BorderSide(color: c.primary.withValues(alpha: 0.2))),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _pinnedOpen = !_pinnedOpen),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DbSpace.x5,
                vertical: DbSpace.x3,
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.pin, size: 15, color: c.primary, fill: 1),
                  const SizedBox(width: DbSpace.x2),
                  Text(
                    context.t('chat.pinnedCount', {'n': '${_pinned.length}'}),
                    style: DbType.label.copyWith(color: c.primary),
                  ),
                  const SizedBox(width: DbSpace.x3),
                  Expanded(
                    child: Text(
                      _pinned.first.body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.caption.copyWith(color: c.textMuted),
                    ),
                  ),
                  Icon(
                    _pinnedOpen
                        ? LucideIcons.chevronUp
                        : LucideIcons.chevronDown,
                    size: 20,
                    color: c.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (_pinnedOpen)
            Container(
              constraints: const BoxConstraints(maxHeight: 200),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: ListView.builder(
                itemCount: _pinned.length,
                itemBuilder: (context, i) {
                  final p = _pinned[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DbSpace.x5,
                      vertical: DbSpace.x2,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                p.senderUsername,
                                style: DbType.label.copyWith(color: c.primary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                p.body,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DbType.caption.copyWith(color: c.text),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(LucideIcons.pin,
                              size: 17, color: c.textMuted),
                          onPressed: () async {
                            await context
                                .read<ChatProvider>()
                                .pinMessage(widget.conversationId, p.id, false);
                            _refreshPinned();
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  //  Day divider
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildDayDivider(DbColors c, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x4),
      child: Center(
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: DbSpace.x3, vertical: 5),
          decoration:
              BoxDecoration(color: c.surfaceAlt, borderRadius: DbRadius.rPill),
          child: Text(
            label,
            style: DbType.label.copyWith(color: c.textMuted, fontSize: 10.5),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  //  Jump to latest pill
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildJumpToBottom(DbColors c) {
    return Center(
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        elevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.14),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _scrollToBottom,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: DbSpace.x4, vertical: DbSpace.x2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.arrowDown, size: 16, color: c.primary),
                const SizedBox(width: DbSpace.x2),
                Text(context.t('auto.jump_to_latest'),
                    style: DbType.caption
                        .copyWith(color: c.text, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Attach sheet option — tinted icon tile, matching the pattern used
//  for course cards and result cards elsewhere in the app.
// ═══════════════════════════════════════════════════════════════════
class _AttachOption extends StatelessWidget {
  const _AttachOption({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final DbColors palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    return DbCard(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x5),
      radius: 12,
      color: c.surfaceAlt,
      borderColor: c.border,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.primary.withValues(alpha: 0.12),
              borderRadius: DbRadius.rMd,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 22, color: c.primary),
          ),
          const SizedBox(height: DbSpace.x2),
          Text(label,
              style: DbType.body
                  .copyWith(color: c.text, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Conversation menu row
// ═══════════════════════════════════════════════════════════════════
class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final DbColors palette;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    final fg = destructive ? c.danger : c.text;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: DbSpace.x5, vertical: DbSpace.x3 + 2),
          child: Row(
            children: [
              Icon(icon, size: 20, color: destructive ? c.danger : c.textMuted),
              const SizedBox(width: DbSpace.x4),
              Text(label,
                  style: DbType.bodyLg
                      .copyWith(color: fg, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}
