import 'dart:async';

import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../widgets/db/db.dart';
import 'package:provider/provider.dart';

import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});
  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _titleController = TextEditingController();
  final _searchController = TextEditingController();
  final Map<int, Map<String, dynamic>> _selected = {};
  Timer? _debounce;
  List<Map<String, dynamic>> _results = [];
  bool _creating = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _titleController.dispose();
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
      final chat = context.read<ChatProvider>();
      final r = await chat.searchUsers(q);
      if (mounted) setState(() => _results = r);
    });
  }

  void _toggle(Map<String, dynamic> user) {
    final id = (user['id'] as num).toInt();
    setState(() {
      if (_selected.containsKey(id)) {
        _selected.remove(id);
      } else {
        _selected[id] = user;
      }
    });
  }

  Future<void> _create() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Group needs a title')),
      );
      return;
    }
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one member')),
      );
      return;
    }
    setState(() => _creating = true);
    final chat = context.read<ChatProvider>();
    final conv = await chat.createGroup(title, _selected.keys.toList());
    setState(() => _creating = false);
    if (conv != null && mounted) {
      Navigator.pushReplacementNamed(
        context,
        '/chat/thread',
        arguments: {'chatId': conv.id},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New group'),
        actions: [
          TextButton(
            onPressed: _creating ? null : _create,
            child: _creating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm),
                  )
                : const Text('Create'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: 'Group name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (_selected.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              height: 50,
              alignment: Alignment.centerLeft,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: _selected.values.map((u) {
                  final name = (u['username'] ?? 'User').toString();
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Chip(
                      avatar: ChatAvatar(name: name, size: 24),
                      label: Text(name),
                      onDeleted: () => _toggle(u),
                    ),
                  );
                }).toList(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Add members…',
                prefixIcon: const Icon(LucideIcons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Text(
                      'Search users to add',
                      style: TextStyle(color: Theme.of(context).disabledColor),
                    ),
                  )
                : ListView.separated(
                    itemCount: _results.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final u = _results[i];
                      final id = (u['id'] as num).toInt();
                      final name = (u['username'] ?? 'User').toString();
                      final isSel = _selected.containsKey(id);
                      return ListTile(
                        leading: ChatAvatar(name: name),
                        title: Text(name),
                        subtitle: Text((u['email'] ?? '').toString()),
                        trailing: Icon(
                          isSel
                              ? LucideIcons.checkCircle
                              : LucideIcons.circle,
                          color: isSel
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        onTap: () => _toggle(u),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
