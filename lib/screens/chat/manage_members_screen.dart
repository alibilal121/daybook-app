import 'dart:async';

import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../widgets/db/db.dart';
import 'package:provider/provider.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';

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
        setState(() => _results = []);
        return;
      }
      final chat = context.read<ChatProvider>();
      final r = await chat.searchUsers(q);
      if (mounted) setState(() => _results = r);
    });
  }

  Future<void> _add(int userId) async {
    setState(() => _busy = true);
    final chat = context.read<ChatProvider>();
    final ok = await chat.addParticipants(widget.conversationId, [userId]);
    if (mounted) {
      setState(() {
        _busy = false;
        _adding = false;
        _results = [];
        _search.clear();
      });
      if (ok) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Member added')));
      }
    }
  }

  Future<void> _remove(int userId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove member?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    final chat = context.read<ChatProvider>();
    await chat.removeParticipant(widget.conversationId, userId);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatProvider>(
      builder: (context, chat, _) {
        final conv = chat.conversationById(widget.conversationId);
        final members = conv?.participants ?? [];
        final myId = chat.myUserId;
        final myRole = conv?.myRole ?? 'member';
        final canManage = myRole == 'owner' || myRole == 'admin';

        return Scaffold(
          appBar: AppBar(
            title: const Text('Manage members'),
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
                  padding: const EdgeInsets.all(12),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Column(
                    children: [
                      TextField(
                        controller: _search,
                        onChanged: _onSearch,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Search users to add',
                          prefixIcon: const Icon(LucideIcons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      if (_results.isNotEmpty)
                        Container(
                          constraints: const BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            itemCount: _results.length,
                            itemBuilder: (context, i) {
                              final u = _results[i];
                              final id = (u['id'] as num).toInt();
                              if (members.any((m) => m.id == id)) {
                                return const SizedBox.shrink();
                              }
                              final name = (u['username'] ?? 'User').toString();
                              return ListTile(
                                leading: ChatAvatar(name: name),
                                title: Text(name),
                                subtitle: Text((u['email'] ?? '').toString()),
                                trailing: _busy
                                    ? const SizedBox(
                                        height: 16,
                                        width: 16,
                                        child: const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm),
                                      )
                                    : const Icon(LucideIcons.plus),
                                onTap: _busy ? null : () => _add(id),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  itemCount: members.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final m = members[i];
                    final isOwner = m.role == 'owner';
                    final isAdmin = m.role == 'admin';
                    return ListTile(
                      leading:
                          ChatAvatar(name: m.username, avatarUrl: m.avatar),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(m.username,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                          if (m.id == myId)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Text('(you)',
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.grey)),
                            ),
                          if (isOwner)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Chip(
                                label: Text('Owner',
                                    style: TextStyle(fontSize: 10)),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                              ),
                            ),
                          if (isAdmin)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Chip(
                                label: Text('Admin',
                                    style: TextStyle(fontSize: 10)),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                              ),
                            ),
                        ],
                      ),
                      trailing: (canManage && !isOwner && m.id != myId)
                          ? IconButton(
                              icon: const Icon(LucideIcons.minusCircle,
                                  color: Colors.red),
                              onPressed: _busy ? null : () => _remove(m.id),
                            )
                          : null,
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
