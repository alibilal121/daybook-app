import 'dart:async';
import 'package:daybook_app/widgets/db/db.dart';

import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/audio/voice_service.dart';
import '../../core/config/app_config.dart';
import '../../core/upload/upload_service.dart';
import '../../models/chat.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/chat/chat_picker_sheet.dart';
import '../../widgets/chat/emoji_picker.dart';
import '../../widgets/chat/message_bubble.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final chat = context.read<ChatProvider>();
      await chat.loadMessages(widget.conversationId);
      _refreshPinned();
      _scrollToBottom();
      final msgs = chat.messagesFor(widget.conversationId);
      if (msgs.isNotEmpty) {
        chat.markRead(widget.conversationId, msgs.last.id);
      }
    });
  }

  @override
  void dispose() {
    VoiceService.dispose();
    _typingTimer?.cancel();
    _controller.dispose();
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
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _onTextChanged(String _) {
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
    _scrollToBottom();
  }

  // ── Attachments ──────────────────────────────────
  void _showAttachSheet() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: const Text('Photo from gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.paperclip),
              title: const Text('Document'),
              onTap: () {
                Navigator.pop(ctx);
                _pickFile();
              },
            ),
          ],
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

  Future<void> _uploadAndSend(String path, {required String kind}) async {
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
      if (mounted) _snack('Microphone permission denied');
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
      if (mounted) _snack('Recording too short');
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

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── Message actions ──────────────────────────────
  Future<void> _forwardMessage(ChatMessage msg) async {
    final target = await showChatPicker(context);
    if (target == null) return;
    final chat = context.read<ChatProvider>();
    await chat.sendMessage(
      target.id,
      msg.body,
      attachmentUrl: msg.attachmentUrl,
      attachmentType: msg.attachmentType,
      metadata: msg.metadata,
    );
    if (mounted) _snack('Forwarded');
  }

  Future<void> _pinMessage(ChatMessage msg) async {
    final chat = context.read<ChatProvider>();
    final isPinned = _pinned.any((p) => p.id == msg.id);
    final ok = await chat.pinMessage(widget.conversationId, msg.id, !isPinned);
    if (!ok) {
      if (mounted) _snack('Pin failed');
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
      if (mounted) _snack('Star failed');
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete message?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: DbColors.of(ctx).danger),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    final chat = context.read<ChatProvider>();
    await chat.deleteMessage(widget.conversationId, msg.id);
  }

  // ── Conversation menu ────────────────────────────
  void _showConversationMenu(Conversation? conv) {
    if (conv == null) return;
    final isGroup = conv.isGroup;
    final isOwner = conv.myRole == 'owner';
    final isAdmin = conv.myRole == 'admin' || isOwner;

    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(conv.muted
                  ? LucideIcons.bellRing
                  : LucideIcons.bellOff),
              title: Text(conv.muted ? 'Unmute' : 'Mute'),
              onTap: () async {
                Navigator.pop(ctx);
                final chat = context.read<ChatProvider>();
                await chat.muteConversation(conv.id, !conv.muted);
              },
            ),
            if (isGroup && isAdmin)
              ListTile(
                leading: const Icon(LucideIcons.pencil),
                title: const Text('Rename group'),
                onTap: () {
                  Navigator.pop(ctx);
                  _renameGroup(conv);
                },
              ),
            if (isGroup)
              ListTile(
                leading: const Icon(LucideIcons.users),
                title: const Text('Manage members'),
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
              ListTile(
                leading: const Icon(LucideIcons.logOut, color: Colors.red),
                title: const Text('Leave group',
                    style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final chat = context.read<ChatProvider>();
                  final ok = await chat.leaveConversation(conv.id);
                  if (ok && mounted) Navigator.pop(context);
                },
              ),
            if (isGroup && isOwner)
              ListTile(
                leading: const Icon(LucideIcons.trash2, color: Colors.red),
                title: const Text('Delete group',
                    style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final chat = context.read<ChatProvider>();
                  final ok = await chat.deleteConversation(conv.id);
                  if (ok && mounted) Navigator.pop(context);
                },
              ),
            if (!isGroup)
              ListTile(
                leading: const Icon(LucideIcons.trash2, color: Colors.red),
                title: const Text('Delete chat',
                    style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final chat = context.read<ChatProvider>();
                  final ok = await chat.deleteConversation(conv.id);
                  if (ok && mounted) Navigator.pop(context);
                },
              ),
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
        title: const Text('Rename group'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(hintText: 'Group name'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );
    ctrl.dispose();
    if (newTitle == null || newTitle.isEmpty) return;
    final chat = context.read<ChatProvider>();
    final ok = await chat.renameGroup(conv.id, newTitle);
    if (ok && mounted) _snack('Renamed');
  }

  // ── Day grouping ─────────────────────────────────
  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) {
      // DateTime.weekday is 1..7 (Mon..Sun) — map it explicitly.
      const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return names[d.weekday - 1];
    }
    return '${d.day}/${d.month}/${d.year}';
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

        // Group messages by day for rendering
        final grouped = <String, List<ChatMessage>>{};
        for (final m in messages) {
          final key = _dayLabel(m.createdAt);
          grouped.putIfAbsent(key, () => []).add(m);
        }
        final dayKeys = grouped.keys.toList();

        return Scaffold(
          backgroundColor: c.bg,
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                ChatAvatar(
                  name: name,
                  isGroup: conv?.isGroup ?? false,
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
                        typing.isNotEmpty
                            ? 'typing…'
                            : (conv?.isGroup == true
                                ? '${conv?.participants.length ?? 0} members'
                                : (chat.connected ? 'online' : 'offline')),
                        style: DbType.label.copyWith(
                          color: typing.isNotEmpty
                              ? c.primary
                              : c.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(LucideIcons.moreVertical),
                onPressed: () => _showConversationMenu(conv),
              ),
            ],
          ),
          body: Column(
            children: [
              // ── Pinned messages card ──
              if (_pinned.isNotEmpty) _buildPinnedCard(c),

              // ── Messages list ──
              Expanded(
                child: chat.loadingThread && messages.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(DbSpace.x5),
                        child: DbListSkeleton(rows: 6, showAvatar: true),
                      )
                    : messages.isEmpty
                        ? const DbEmptyState(
                            icon: LucideIcons.hand,
                            title: 'Say hello',
                            body: 'Send the first message to start the chat.',
                          )
                        : ListView.builder(
                            controller: _scroll,
                            padding: const EdgeInsets.symmetric(
                              vertical: DbSpace.x3,
                              horizontal: DbSpace.x4,
                            ),
                            itemCount: dayKeys.length,
                            itemBuilder: (context, dayIdx) {
                              final dayKey = dayKeys[dayIdx];
                              final dayMsgs = grouped[dayKey]!;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Day divider — centered pill
                                  _buildDayDivider(c, dayKey),
                                  ...dayMsgs.asMap().entries.map((entry) {
                                    final i = entry.key;
                                    final m = entry.value;
                                    final prev = i > 0 ? dayMsgs[i - 1] : null;
                                    return MessageBubble(
                                      message: m,
                                      showSender: (conv?.isGroup ?? false) &&
                                          !m.isMe &&
                                          (prev == null ||
                                              prev.senderId != m.senderId),
                                      onReply: () =>
                                          setState(() => _replyingTo = m),
                                      onDelete: () => _deleteMessage(m),
                                      onReact: (emoji) {
                                        context
                                            .read<ChatProvider>()
                                            .sendReaction(m.id, emoji);
                                      },
                                      onForward: () => _forwardMessage(m),
                                      onPin: () => _pinMessage(m),
                                      onStar: () => _starMessage(m),
                                      isStarred: _starredIds.contains(m.id),
                                    );
                                  }),
                                ],
                              );
                            },
                          ),
              ),

              // ── Reply preview ──
              if (_replyingTo != null) _buildReplyPreview(c),

              // ── Upload progress ──
              if (_uploading)
                LinearProgressIndicator(
                  value: _uploadProgress,
                  minHeight: 3,
                  backgroundColor: c.surfaceAlt,
                  valueColor: AlwaysStoppedAnimation(c.primary),
                ),

              // ── Input row (or recording) ──
              SafeArea(
                top: false,
                child: _recording
                    ? _buildRecordingRow(c)
                    : _buildInputRow(c),
              ),
            ],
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
                  Icon(LucideIcons.pin, size: 14, color: c.primary),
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
                    size: 18,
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
                              size: 16, color: c.textMuted),
                          onPressed: () async {
                            await context
                                .read<ChatProvider>()
                                .pinMessage(
                                    widget.conversationId, p.id, false);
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
          padding: const EdgeInsets.symmetric(
              horizontal: DbSpace.x3, vertical: 5),
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            borderRadius: DbRadius.rPill,
          ),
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
        horizontal: DbSpace.x4,
        vertical: DbSpace.x3,
      ),
      decoration: BoxDecoration(
        color: c.primarySubtle,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.reply, size: 16, color: c.primary),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Replying to ${_replyingTo!.senderUsername}',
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
            icon: Icon(LucideIcons.x, size: 18, color: c.textMuted),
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
        horizontal: DbSpace.x4,
        vertical: DbSpace.x3,
      ),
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
            decoration: BoxDecoration(
              color: c.danger,
              shape: BoxShape.circle,
            ),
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
            child: Text(
              'Recording...',
              style: DbType.caption.copyWith(color: c.textMuted),
            ),
          ),
          Material(
            color: c.primary,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _stopAndSendVoice,
              child: const Padding(
                padding: EdgeInsets.all(DbSpace.x3),
                child: Icon(LucideIcons.send, size: 20, color: Colors.white),
              ),
            ),
          ),
        ],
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
        horizontal: DbSpace.x2,
        vertical: DbSpace.x2,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton(
            icon: Icon(LucideIcons.smile,
                size: 22, color: c.textMuted),
            onPressed: () {
              showModalBottomSheet(
                context: context,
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
            icon: Icon(LucideIcons.paperclip, size: 22, color: c.textMuted),
            onPressed: _uploading ? null : _showAttachSheet,
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: DbRadius.rXl,
                border: Border.all(color: c.border),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: DbSpace.x4,
                vertical: DbSpace.x1,
              ),
              child: TextField(
                controller: _controller,
                onChanged: _onTextChanged,
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: DbType.body.copyWith(color: c.text, fontSize: 14.5),
                decoration: InputDecoration(
                  hintText: 'Message...',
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
              onTap: _uploading
                  ? null
                  : (hasText ? _send : _startRecording),
              child: Padding(
                padding: const EdgeInsets.all(DbSpace.x3),
                child: Icon(
                  hasText ? LucideIcons.send : LucideIcons.mic,
                  size: 20,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
