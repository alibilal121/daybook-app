import 'dart:async';
import 'package:daybook_app/widgets/db/db.dart';

import 'package:flutter/material.dart';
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
              leading: const Icon(Icons.image),
              title: const Text('Photo from gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.attach_file),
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
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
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
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined),
              title: Text(conv.muted ? 'Unmute' : 'Mute'),
              onTap: () async {
                Navigator.pop(ctx);
                final chat = context.read<ChatProvider>();
                await chat.muteConversation(conv.id, !conv.muted);
              },
            ),
            if (isGroup && isAdmin)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Rename group'),
                onTap: () {
                  Navigator.pop(ctx);
                  _renameGroup(conv);
                },
              ),
            if (isGroup)
              ListTile(
                leading: const Icon(Icons.group_outlined),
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
                leading: const Icon(Icons.exit_to_app, color: Colors.red),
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
                leading: const Icon(Icons.delete_outline, color: Colors.red),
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
                leading: const Icon(Icons.delete_outline, color: Colors.red),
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
    final theme = Theme.of(context);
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
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16)),
                      Text(
                        typing.isNotEmpty
                            ? 'typing…'
                            : (conv?.isGroup == true
                                ? '${conv?.participants.length ?? 0} members'
                                : (chat.connected ? 'online' : 'offline')),
                        style: TextStyle(
                          fontSize: 11,
                          color: typing.isNotEmpty
                              ? theme.colorScheme.primary
                              : theme.disabledColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.more_vert),
                onPressed: () => _showConversationMenu(conv),
              ),
            ],
          ),
          body: Column(
            children: [
              if (_pinned.isNotEmpty)
                Container(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.4),
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () => setState(() => _pinnedOpen = !_pinnedOpen),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              const Icon(Icons.push_pin, size: 14),
                              const SizedBox(width: 8),
                              Text('${_pinned.length} pinned',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _pinned.first.body,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Icon(
                                  _pinnedOpen
                                      ? Icons.expand_less
                                      : Icons.expand_more,
                                  size: 18),
                            ],
                          ),
                        ),
                      ),
                      if (_pinnedOpen)
                        Container(
                          constraints: const BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            itemCount: _pinned.length,
                            itemBuilder: (context, i) {
                              final p = _pinned[i];
                              return ListTile(
                                dense: true,
                                title: Text(p.senderUsername,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                                subtitle: Text(p.body,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                                trailing: IconButton(
                                  icon: const Icon(Icons.push_pin, size: 16),
                                  onPressed: () async {
                                    final chat = context.read<ChatProvider>();
                                    await chat.pinMessage(
                                        widget.conversationId, p.id, false);
                                    _refreshPinned();
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: chat.loadingThread && messages.isEmpty
                    ? const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6))
                    : messages.isEmpty
                        ? const Center(child: Text('Say hello'))
                        : ListView.builder(
                            controller: _scroll,
                            padding: const EdgeInsets.symmetric(
                                vertical: 12, horizontal: 8),
                            itemCount: dayKeys.length,
                            itemBuilder: (context, dayIdx) {
                              final dayKey = dayKeys[dayIdx];
                              final dayMsgs = grouped[dayKey]!;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    child: Row(
                                      children: [
                                        const Expanded(child: Divider()),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12),
                                          child: Text(dayKey,
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color: theme.disabledColor)),
                                        ),
                                        const Expanded(child: Divider()),
                                      ],
                                    ),
                                  ),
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
              if (_replyingTo != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  color: theme.colorScheme.primaryContainer,
                  child: Row(
                    children: [
                      const Icon(Icons.reply, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Replying to ${_replyingTo!.senderUsername}',
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.bold)),
                            Text(_replyingTo!.body,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(() => _replyingTo = null),
                      ),
                    ],
                  ),
                ),
              if (_uploading) LinearProgressIndicator(value: _uploadProgress),
              SafeArea(
                top: false,
                child: _recording
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        color: theme.colorScheme.surface,
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: _cancelVoice,
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.fiber_manual_record,
                                color: Colors.red, size: 12),
                            const SizedBox(width: 6),
                            Text(formatVoiceDuration(_recordSeconds),
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text('Recording...',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: theme.disabledColor)),
                            ),
                            IconButton.filled(
                              icon: const Icon(Icons.send),
                              onPressed: _stopAndSendVoice,
                            ),
                          ],
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          border: Border(
                              top: BorderSide(color: theme.dividerColor)),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.emoji_emotions_outlined),
                              onPressed: () {
                                showModalBottomSheet(
                                  context: context,
                                  builder: (ctx) => EmojiPickerSheet(
                                    onPick: (emoji) {
                                      final t = _controller.text + emoji;
                                      _controller.text = t;
                                      _controller.selection =
                                          TextSelection.collapsed(
                                              offset: t.length);
                                      setState(() {});
                                    },
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.attach_file),
                              onPressed: _uploading ? null : _showAttachSheet,
                            ),
                            Expanded(
                              child: TextField(
                                controller: _controller,
                                onChanged: _onTextChanged,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _send(),
                                decoration: InputDecoration(
                                  hintText: 'Message...',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (_controller.text.trim().isEmpty)
                              IconButton.filled(
                                icon: const Icon(Icons.mic),
                                onPressed: _uploading ? null : _startRecording,
                              )
                            else
                              IconButton.filled(
                                icon: const Icon(Icons.send),
                                onPressed: _send,
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
