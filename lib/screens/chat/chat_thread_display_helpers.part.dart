part of 'chat_thread_screen.dart';

// Render helpers extracted verbatim from _ChatThreadScreenState.
extension _ChatThreadDisplayHelpers on _ChatThreadScreenState {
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
            onTap: () => _updateState(() => _pinnedOpen = !_pinnedOpen),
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
}
