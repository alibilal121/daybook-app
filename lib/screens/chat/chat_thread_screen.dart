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

import '../../core/audio/voice_service.dart';
import '../../core/config/app_config.dart';
import '../../core/i18n/l10n.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/upload/upload_service.dart';
import '../../models/chat.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/chat/chat_picker_sheet.dart';
import '../../widgets/chat/emoji_picker.dart';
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
  final _scroll = ScrollController();
  Timer? _typingTimer;
  ChatMessage? _replyingTo;

  bool _uploading = false;
  double _uploadProgress = 0;
  bool _recording = false;
  int _recordSeconds = 0;

  List<PinnedMessage> _pinned = [];
  bool _pinnedOpen = false;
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
      _scrollToBottom();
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
    VoiceService.dispose();
    _typingTimer?.cancel();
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

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: DbMotion.base,
          curve: DbMotion.easeOut,
        );
      }
    });
  }

  void _onTextChanged(String _) {
    // Persist draft
    SharedPreferences.getInstance().then((prefs) {
      final txt = _controller.text;
      if (txt.trim().isEmpty) {
        prefs.remove('chat_draft_${widget.conversationId}');
      } else {
        prefs.setString('chat_draft_${widget.conversationId}', txt);
      }
    }).catchError((_) {});
    final chat = context.read<ChatProvider>();
    chat.emitTyping(widget.conversationId, true);
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(milliseconds: 1500), () {
      chat.emitTyping(widget.conversationId, false);
    });
    setState(() {});
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final chat = context.read<ChatProvider>();
    _controller.clear();
    chat.emitTyping(widget.conversationId, false);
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
      final result = await FilePicker.platform.pickFiles();
      if (result == null || result.files.isEmpty) return;
      final path = result.files.first.path;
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

  // ── Voice ────────────────────────────────────────
  Future<void> _startRecording() async {
    final ok = await VoiceService.start(onTick: (s) {
      if (mounted) setState(() => _recordSeconds = s);
    });
    if (!ok) {
      if (mounted) _snack(context.t('speaking.permissionDenied'));
      return;
    }
    setState(() {
      _recording = true;
      _recordSeconds = 0;
    });
  }

  Future<void> _stopAndSendVoice() async {
    if (!_recording) return;
    final path = await VoiceService.stop();
    setState(() => _recording = false);
    if (path == null) return;
    if (_recordSeconds < 1) {
      if (mounted) _snack(context.t('chat.recordingTooShort'));
      return;
    }
    await _uploadAndSend(path, kind: 'audio');
  }

  Future<void> _cancelVoice() async {
    if (!_recording) return;
    await VoiceService.cancel();
    setState(() {
      _recording = false;
      _recordSeconds = 0;
    });
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final atBottom =
        _scroll.position.pixels >= _scroll.position.maxScrollExtent - 80;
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
    if (mounted) _snack(isPinned ? 'Unpinned' : 'Pinned');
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
        title: const Text('Delete message?'),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18.0)),
      ),
      builder: (ctx) => SafeArea(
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
                  if (mounted) _snack(context.t('chat.conversationUnmuted'));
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
                  if (ok && mounted) _snack(context.t('chat.menu.blockedUser'));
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
                if (ok && mounted) _snack(context.t('chat.menu.clearedChat'));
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
    );
  }

  Future<void> _renameGroup(Conversation conv) async {
    final ctrl = TextEditingController(text: conv.title ?? '');
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.0)),
        title: const Text('Rename group'),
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

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Consumer<ChatProvider>(
      builder: (context, chat, _) {
        final conv = chat.conversationById(widget.conversationId);
        final messages = chat.messagesFor(widget.conversationId);
        final typing = chat.typingFor(widget.conversationId);
        final name = conv?.displayName(myId: chat.myUserId) ?? 'Chat';
        final isGroup = conv?.isGroup ?? false;
        final isTyping = typing.isNotEmpty;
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

        return Scaffold(
          backgroundColor: c.bg,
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
                      : null,
                  title: Row(
                    children: [
                      ChatAvatar(
                        name: name,
                        isGroup: isGroup,
                        avatarUrl: conv?.avatar,
                        size: 36,
                      ),
                      const SizedBox(width: DbSpace.x3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DbType.titleLg.copyWith(color: c.text),
                            ),
                            Text(
                              isGroup
                                  ? '${conv?.participants.length ?? 0} ${context.t('chat.members')}'
                                  : ((() {
                                      final other = conv?.otherParticipant(
                                          myId: chat.myUserId);
                                      if (other != null &&
                                          chat.isUserOnline(other.id)) {
                                        return context.t('chat.online');
                                      }
                                      final ls = other?.lastSeen;
                                      if (ls == null) {
                                        return context.t('chat.offline');
                                      }
                                      final d = DateTime.now().difference(ls);
                                      if (d.inMinutes < 1) {
                                        return context
                                            .t('chat.lastSeenJustNow');
                                      }
                                      if (d.inMinutes < 60) {
                                        return context.t('chat.lastSeenMin',
                                            {'n': '${d.inMinutes}'});
                                      }
                                      if (d.inHours < 24) {
                                        return context.t('chat.lastSeenHour',
                                            {'n': '${d.inHours}'});
                                      }
                                      return '${context.t('chat.lastSeenPrefix')}${ls.day}/${ls.month}';
                                    })()),
                              style: DbType.label
                                  .copyWith(color: c.textMuted, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(LucideIcons.search, size: 22),
                      onPressed: () =>
                          setState(() => _searchOpen = !_searchOpen),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.moreVertical),
                      onPressed: () => _showConversationMenu(conv),
                    ),
                  ],
                ),
          body: JournalWallpaper(
            child: Stack(
              children: [
                Column(
                  children: [
                    if (_pinned.isNotEmpty) _buildPinnedCard(c),
                    Expanded(
                      child: chat.loadingThread && messages.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(DbSpace.x5),
                              child: DbListSkeleton(rows: 6, showAvatar: true),
                            )
                          : messages.isEmpty
                              ? DbEmptyState(
                                  icon: LucideIcons.hand,
                                  title: context.t('chat.sayHello'),
                                  body:
                                      'Send the first message to start the chat.',
                                )
                              : ListView.builder(
                                  controller: _scroll,
                                  padding: const EdgeInsets.fromLTRB(
                                    DbSpace.x3, // 12  horizontal
                                    DbSpace.x2, //  8  top
                                    DbSpace.x3, // 12  horizontal
                                    DbSpace.x4, // 16  bottom
                                  ),
                                  itemCount:
                                      dayKeys.length + (isTyping ? 1 : 0),
                                  itemBuilder: (context, idx) {
                                    if (idx == dayKeys.length) {
                                      // Trailing typing bubble, outside any day group.
                                      return const TypingIndicatorBubble();
                                    }
                                    final dayKey = dayKeys[idx];
                                    final dayMsgs = grouped[dayKey]!;
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _buildDayDivider(c, dayKey),
                                        ...dayMsgs.asMap().entries.map((entry) {
                                          final i = entry.key;
                                          final m = entry.value;
                                          final prev =
                                              i > 0 ? dayMsgs[i - 1] : null;
                                          final next = i < dayMsgs.length - 1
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
                                                  m.id > _lastReadMessageId! &&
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
                                                  child: Row(
                                                    children: [
                                                      const Expanded(
                                                          child: Divider(
                                                              thickness: 1)),
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal:
                                                                    DbSpace.x3),
                                                        child: Text(
                                                          context.t(
                                                              'chat.unreadMessages'),
                                                          style: DbType.label
                                                              .copyWith(
                                                            color: c.primary,
                                                            fontSize: 11,
                                                            letterSpacing: 0,
                                                          ),
                                                        ),
                                                      ),
                                                      const Expanded(
                                                          child: Divider(
                                                              thickness: 1)),
                                                    ],
                                                  ),
                                                ),
                                              MessageBubble(
                                                message: m,
                                                selectMode: _selectMode,
                                                selected:
                                                    _selectedIds.contains(m.id),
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
                                                onStar: () => _starMessage(m),
                                                onRetry: m.isFailed
                                                    ? () => context
                                                        .read<ChatProvider>()
                                                        .retryPending(widget
                                                            .conversationId)
                                                    : null,
                                                isStarred:
                                                    _starredIds.contains(m.id),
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
                    if (_replyingTo != null) _buildReplyPreview(c),
                    if (_uploading)
                      LinearProgressIndicator(
                        value: _uploadProgress,
                        minHeight: 3,
                        backgroundColor: c.surfaceAlt,
                        valueColor: AlwaysStoppedAnimation(c.primary),
                      ),
                    if (!_selectMode)
                      SafeArea(
                        top: false,
                        child: _recording
                            ? _buildRecordingRow(c)
                            : _buildInputRow(c),
                      ),
                  ],
                ),
                if (_showJump)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 90,
                    child: _buildJumpToBottom(c),
                  ),
              ],
            ),
          ),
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
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.border)),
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
                    '${_pinned.length} pinned',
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
  //  Reply preview
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildReplyPreview(DbColors c) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: DbSpace.x4, vertical: DbSpace.x3),
      decoration: BoxDecoration(
        color: c.primarySubtle,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.reply, size: 17, color: c.primary),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${context.t('chat.replyingTo')} ${_replyingTo!.senderUsername}',
                  style: DbType.label.copyWith(color: c.primary),
                ),
                const SizedBox(height: 2),
                Text(
                  _replyingTo!.body,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.caption.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(LucideIcons.x, size: 19, color: c.textMuted),
            onPressed: () => setState(() => _replyingTo = null),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  //  Recording row
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildRecordingRow(DbColors c) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: DbSpace.x4, vertical: DbSpace.x3),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(LucideIcons.x, color: c.danger),
            onPressed: _cancelVoice,
          ),
          const SizedBox(width: DbSpace.x2),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: c.danger, shape: BoxShape.circle),
          ),
          const SizedBox(width: DbSpace.x2),
          Text(
            formatVoiceDuration(_recordSeconds),
            style: DbType.titleLg.copyWith(
              color: c.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Text(context.t('auto.recording'),
                style: DbType.caption.copyWith(color: c.textMuted)),
          ),
          Material(
            color: c.primary,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _stopAndSendVoice,
              child: const Padding(
                padding: EdgeInsets.all(DbSpace.x3),
                child: Icon(LucideIcons.send,
                    size: 20, color: Colors.white, fill: 1),
              ),
            ),
          ),
        ],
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

  // ═══════════════════════════════════════════════════════════════════
  //  Input row
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildInputRow(DbColors c) {
    final hasText = _controller.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: DbSpace.x2, vertical: DbSpace.x2),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            icon: Icon(LucideIcons.smilePlus, size: 23, color: c.textMuted),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: c.surface,
                showDragHandle: true,
                shape: const RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(18.0)),
                ),
                builder: (ctx) => EmojiPickerSheet(
                  onPick: (emoji) {
                    final t = _controller.text + emoji;
                    _controller.text = t;
                    _controller.selection =
                        TextSelection.collapsed(offset: t.length);
                    setState(() {});
                  },
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(LucideIcons.paperclip, size: 23, color: c.textMuted),
            onPressed: _uploading ? null : _showAttachSheet,
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: DbRadius.rPill,
              ),
              padding: const EdgeInsets.symmetric(
                  horizontal: DbSpace.x4, vertical: DbSpace.x1),
              child: TextField(
                controller: _controller,
                onChanged: _onTextChanged,
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: DbType.body.copyWith(color: c.text, fontSize: 14.5),
                decoration: InputDecoration(
                  hintText: context.t('auto.message_2'),
                  hintStyle: DbType.body.copyWith(color: c.textFaint),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: DbSpace.x3),
                ),
              ),
            ),
          ),
          const SizedBox(width: DbSpace.x1),
          Material(
            color: c.primary,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _uploading ? null : (hasText ? _send : _startRecording),
              child: Padding(
                padding: const EdgeInsets.all(DbSpace.x3),
                child: Icon(
                  hasText ? LucideIcons.send : LucideIcons.mic,
                  size: 20,
                  color: Colors.white,
                  fill: 1,
                ),
              ),
            ),
          ),
        ],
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
