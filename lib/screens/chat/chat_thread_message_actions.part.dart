part of 'chat_thread_screen.dart';

// Extracted without changing widget or interaction behavior.
extension _ChatThreadMessageActions on _ChatThreadScreenState {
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
          : context.t('chat.messagePinned'));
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
    _updateState(() {
      if (isStarred) {
        _starredIds.remove(msg.id);
      } else {
        _starredIds.add(msg.id);
      }
    });
    if (mounted) {
      _snack(context
          .t(isStarred ? 'chat.removedFromStarred' : 'chat.addedToStarred'));
    }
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
}
