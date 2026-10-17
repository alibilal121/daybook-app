part of 'chat_thread_screen.dart';

// Extracted without changing widget or interaction behavior.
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
                    _updateState(() => _searchOpen = true);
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
}
