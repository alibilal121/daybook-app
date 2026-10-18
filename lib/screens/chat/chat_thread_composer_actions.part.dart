part of 'chat_thread_screen.dart';

// Extracted without changing widget or interaction behavior.
extension _ChatThreadComposerActions on _ChatThreadScreenState {
  Future<void> _refreshPinned() async {
    final chat = context.read<ChatProvider>();
    final list = await chat.loadPinned(widget.conversationId);
    if (mounted) _updateState(() => _pinned = list);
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
    // A thread mounted under one login may finish a debounce after logout.
    // Never let that callback write into the subsequent user's draft keys.
    Future<void> saveDraft() async {
      if (_draftSessionToken == null ||
          _draftSessionToken != SessionTokenStore.instance.token) {
        return;
      }
      final userId = _draftOwnerUserId ?? await ActiveAccount.userId();
      if (userId == null ||
          _draftSessionToken != SessionTokenStore.instance.token) {
        return;
      }
      final key = ChatDraftKeys.forConversation(
          userId: userId, conversationId: widget.conversationId);
      final prefs = await SharedPreferences.getInstance();
      if (_draftSessionToken != SessionTokenStore.instance.token) {
        return;
      }
      if (text.trim().isEmpty) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, text);
      }
    }

    saveDraft().catchError((Object _) {});
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final chat = context.read<ChatProvider>();
    _controller.clear();
    _stopTyping();
    _draftTimer?.cancel();
    final replyId = _replyingTo?.id;
    _updateState(() => _replyingTo = null);
    await chat.sendMessage(widget.conversationId, text, replyToId: replyId);
    try {
      if (_draftSessionToken == SessionTokenStore.instance.token) {
        final owner = _draftOwnerUserId ?? await ActiveAccount.userId();
        if (owner != null &&
            _draftSessionToken == SessionTokenStore.instance.token) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(ChatDraftKeys.forConversation(
              userId: owner, conversationId: widget.conversationId));
        }
      }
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
      if (mounted) _snack(context.t('chat.pickFailed'));
    }
  }

  Future<void> _pickVideo() async {
    try {
      final picker = ImagePicker();
      final x = await picker.pickVideo(source: ImageSource.gallery);
      if (x == null) return;
      await _uploadAndSend(x.path, kind: 'video');
    } catch (e) {
      if (mounted) _snack(context.t('chat.pickFailed'));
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
      if (mounted) _snack(context.t('chat.pickFailed'));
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
    _updateState(() {
      _uploading = true;
      _uploadProgress = 0;
    });
    try {
      final token = SessionTokenStore.instance.token ?? '';
      if (token.isEmpty) throw Exception('Not signed in');

      final res = await UploadService.upload(
        path: path,
        token: token,
        onProgress: (sent, total) {
          if (total > 0 && mounted) {
            _updateState(() => _uploadProgress = sent / total);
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
      if (mounted) _snack(context.t('chat.uploadFailed'));
    } finally {
      if (mounted) _updateState(() => _uploading = false);
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final atBottom = _scroll.position.pixels <= 80;
    final shouldShow = !atBottom;
    if (shouldShow != _showJump && mounted) {
      _updateState(() => _showJump = shouldShow);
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
}
