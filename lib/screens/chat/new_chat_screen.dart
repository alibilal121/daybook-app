import 'dart:async';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/db/db.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});
  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _results = [];
  bool _searching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (q.trim().length < 2) {
        setState(() => _results = []);
        return;
      }
      setState(() => _searching = true);
      final chat = context.read<ChatProvider>();
      final r = await chat.searchUsers(q);
      if (mounted) {
        setState(() {
          _results = r;
          _searching = false;
        });
      }
    });
  }

  Future<void> _startChat(int userId) async {
    final chat = context.read<ChatProvider>();
    final conv = await chat.createDirect(userId);
    if (conv != null && mounted) {
      Navigator.pushReplacementNamed(context, '/chat/thread', arguments: {'chatId': conv.id});
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('New chat'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.userPlus),
            tooltip: 'New group',
            onPressed: () => Navigator.pushNamed(context, '/chat/group'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(DbSpace.x4),
            child: Container(
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: DbRadius.rMd,
                border: Border.all(color: c.border),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearch,
                autofocus: true,
                style: DbType.body.copyWith(color: c.text),
                decoration: InputDecoration(
                  hintText: 'Search by name or email',
                  hintStyle: DbType.body.copyWith(color: c.textFaint),
                  prefixIcon: Icon(LucideIcons.search, size: 19, color: c.textMuted),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: DbSpace.x3),
                ),
              ),
            ),
          ),
          if (_searching)
            LinearProgressIndicator(
              minHeight: 2,
              backgroundColor: c.surfaceAlt,
              valueColor: AlwaysStoppedAnimation(c.primary),
            ),
          Expanded(
            child: _results.isEmpty
                ? DbEmptyState(
              icon: LucideIcons.userSearch,
              title: _searchController.text.trim().length < 2
                  ? 'Find someone to message'
                  : 'No users found',
              body: _searchController.text.trim().length < 2
                  ? 'Type at least 2 characters of a name or email.'
                  : 'Try a different name or email.',
            )
                : ListView.separated(
              itemCount: _results.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: c.border),
              itemBuilder: (context, i) {
                final u = _results[i];
                final name = (u['username'] ?? u['name'] ?? 'User').toString();
                final email = (u['email'] ?? '').toString();
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _startChat((u['id'] as num).toInt()),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: DbSpace.x5, vertical: DbSpace.x3),
                      child: Row(
                        children: [
                          ChatAvatar(name: name, size: 40),
                          const SizedBox(width: DbSpace.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(name, style: DbType.title.copyWith(color: c.text)),
                                if (email.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(email,
                                      style: DbType.caption.copyWith(color: c.textMuted)),
                                ],
                              ],
                            ),
                          ),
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
    );
  }
}