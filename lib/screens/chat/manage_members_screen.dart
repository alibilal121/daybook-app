import 'dart:async';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_action_sheet.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/db/db.dart';

class ManageMembersScreen extends StatefulWidget {
  const ManageMembersScreen({super.key, required this.conversationId});
  final int conversationId;

  @override
  State<ManageMembersScreen> createState() => _ManageMembersScreenState();
}

class _ManageMembersScreenState extends State<ManageMembersScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _results = [];
  bool _adding = false;
  bool _busy = false;
  bool _searching = false;
  int _searchSeq = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (q.trim().length < 2) {
        _searchSeq++;
        setState(() {
          _results = [];
          _searching = false;
        });
        return;
      }
      final seq = ++_searchSeq;
      setState(() => _searching = true);
      final chat = context.read<ChatProvider>();
      final r = await chat.searchUsers(q);
      // Drop stale responses: a faster later request may have already
      // landed while this one was still in flight.
      if (mounted && seq == _searchSeq) {
        setState(() {
          _results = r;
          _searching = false;
        });
      }
    });
  }

  Future<void> _add(int userId) async {
    if (_busy) return;
    setState(() => _busy = true);
    final chat = context.read<ChatProvider>();
    final ok = await chat.addParticipants(widget.conversationId, [userId]);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) {
        _adding = false;
        _results = [];
        _search.clear();
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? context.t('auto.member_added') : context.t('auto.couldnt_add_member_try_again'))));
  }

  Future<void> _setRole(int userId, String role) async {
    if (_busy) return;
    setState(() => _busy = true);
    final chat = context.read<ChatProvider>();
    final ok = await chat.setParticipantRole(widget.conversationId, userId, role);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('chat.failed'))));
    }
  }

  Future<void> _remove(int userId) async {
    if (_busy) return;
    setState(() => _busy = true);
    final c = DbColors.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.0)),
        title: Text(context.t('auto.remove_member')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false), child: Text(context.t('common.cancel'))),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: c.danger),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.t('common.remove'))),
        ],
      ),
    );
    if (!mounted) return;
    if (ok != true) {
      setState(() => _busy = false);
      return;
    }
    final chat = context.read<ChatProvider>();
    final removed = await chat.removeParticipant(widget.conversationId, userId);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!removed) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('auto.couldnt_remove_member_try_again'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Consumer<ChatProvider>(
      builder: (context, chat, _) {
        final conv = chat.conversationById(widget.conversationId);
        final members = conv?.participants ?? [];
        final myId = chat.myUserId;
        final myRole = conv?.myRole ?? 'member';
        final canManage = myRole == 'owner' || myRole == 'admin';

        return Scaffold(
          backgroundColor: c.bg,
          appBar: AppBar(
            title: Text(context.t('auto.manage_members')),
            actions: [
              if (canManage)
                IconButton(
                  icon: Icon(_adding ? LucideIcons.x : LucideIcons.userPlus),
                  onPressed: () => setState(() {
                    _adding = !_adding;
                    _results = [];
                    _search.clear();
                  }),
                ),
            ],
          ),
          body: Column(
            children: [
              if (_adding)
                Container(
                  padding: const EdgeInsets.all(DbSpace.x4),
                  color: c.surfaceAlt,
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: DbRadius.rMd,
                          border: Border.all(color: c.border),
                        ),
                        child: TextField(
                          controller: _search,
                          onChanged: _onSearch,
                          autofocus: true,
                          style: DbType.body.copyWith(color: c.text),
                          decoration: InputDecoration(
                            hintText: context.t('auto.search_users_to_add'),
                            hintStyle: DbType.body.copyWith(color: c.textFaint),
                            prefixIcon: Icon(LucideIcons.search, size: 19, color: c.textMuted),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: DbSpace.x3),
                          ),
                        ),
                      ),
                      if (_searching)
                        const Padding(
                          padding: EdgeInsets.only(top: DbSpace.x2),
                          child: LinearProgressIndicator(minHeight: 2),
                        ),
                      if (_results.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: DbSpace.x2),
                          constraints: const BoxConstraints(maxHeight: 220),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: DbRadius.rMd,
                            border: Border.all(color: c.border),
                          ),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: _results.length,
                            itemBuilder: (context, i) {
                              final u = _results[i];
                              final idRaw = u['id'];
                              if (idRaw is! num) return const SizedBox.shrink();
                              final id = idRaw.toInt();
                              if (members.any((m) => m.id == id)) {
                                return const SizedBox.shrink();
                              }
                              final name = (u['username'] ?? context.t('profile.user')).toString();
                              return Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _busy ? null : () => _add(id),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: DbSpace.x4, vertical: DbSpace.x3),
                                    child: Row(
                                      children: [
                                        ChatAvatar(name: name, size: 36),
                                        const SizedBox(width: DbSpace.x3),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(name,
                                                  style: DbType.body.copyWith(
                                                      color: c.text, fontWeight: FontWeight.w600)),
                                              Text((u['email'] ?? '').toString(),
                                                  style: DbType.caption
                                                      .copyWith(color: c.textMuted)),
                                            ],
                                          ),
                                        ),
                                        Icon(LucideIcons.plus, size: 20, color: c.primary),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              Divider(height: 1, color: c.border),
              Expanded(
                child: conv == null
                    ? DbEmptyState(
                  icon: LucideIcons.users,
                  title: context.t('auto.conversation_unavailable'),
                  body: context.t('auto.this_chat_couldnt_be_found_go_back_and_try_again'),
                )
                    : ListView.separated(
                  itemCount: members.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: c.border),
                  itemBuilder: (context, i) {
                    final m = members[i];
                    final isOwner = m.role == 'owner';
                    final isAdmin = m.role == 'admin';
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: DbSpace.x5, vertical: DbSpace.x3),
                      child: Row(
                        children: [
                          ChatAvatar(name: m.username, avatarUrl: m.avatar, size: 40),
                          const SizedBox(width: DbSpace.x3),
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    m.username,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: DbType.title.copyWith(color: c.text),
                                  ),
                                ),
                                if (m.id == myId)
                                  Padding(
                                    padding: const EdgeInsets.only(left: DbSpace.x2),
                                    child: Text(context.t('chat.you'),
                                        style: DbType.caption.copyWith(color: c.textMuted)),
                                  ),
                                if (isOwner) ...[
                                  const SizedBox(width: DbSpace.x2),
                                  DbPill(label: context.t('auto.owner'), color: c.primary, filled: false),
                                ],
                                if (isAdmin) ...[
                                  const SizedBox(width: DbSpace.x2),
                                  DbPill(label: context.t('auto.admin'), color: c.textMuted, filled: false),
                                ],
                              ],
                            ),
                          ),
                          // Role changes are owner-only on the backend —
                          // an admin can still remove a plain member (but
                          // not promote/demote), so the menu's contents
                          // are gated per-action, not all-or-nothing.
                          if (canManage && !isOwner && m.id != myId)
                            IconButton(
                              icon: Icon(LucideIcons.moreVertical,
                                  color: c.textMuted, size: 20),
                              onPressed: _busy
                                  ? null
                                  : () => showChatActionSheet(
                                        context,
                                        title: m.username,
                                        actions: [
                                          if (myRole == 'owner' && !isAdmin)
                                            ChatAction(
                                              icon: LucideIcons.shieldPlus,
                                              label: context.t('chat.makeAdmin'),
                                              onTap: () =>
                                                  _setRole(m.id, 'admin'),
                                            ),
                                          if (myRole == 'owner' && isAdmin)
                                            ChatAction(
                                              icon: LucideIcons.shieldMinus,
                                              label: context.t('chat.removeAdmin'),
                                              onTap: () =>
                                                  _setRole(m.id, 'member'),
                                            ),
                                          ChatAction(
                                            icon: LucideIcons.userX,
                                            label: context.t('common.remove'),
                                            destructive: true,
                                            onTap: () => _remove(m.id),
                                          ),
                                        ],
                                      ),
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
      },
    );
  }
}