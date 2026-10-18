part of 'chat_thread_screen.dart';

// Conversation tools; message selection lives on the message menu.
extension _ChatThreadConversationMenu on _ChatThreadScreenState {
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
                  label: context
                      .t(isGroup ? 'chat.groupInfo' : 'chat.menu.contactInfo'),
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
}
