import 'dart:async';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/db/db.dart';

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
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Group needs a title')));
      return;
    }
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Add at least one member')));
      return;
    }
    setState(() => _creating = true);
    final chat = context.read<ChatProvider>();
    final conv = await chat.createGroup(title, _selected.keys.toList());
    setState(() => _creating = false);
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
        title: const Text('New group'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: DbSpace.x2),
            child: Center(
              child: _creating
                  ? const Padding(
                padding: EdgeInsets.symmetric(horizontal: DbSpace.x4),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
                  : TextButton(
                onPressed: _create,
                child: Text('Create',
                    style: DbType.button.copyWith(color: c.primary)),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(DbSpace.x4, DbSpace.x4, DbSpace.x4, DbSpace.x2),
            child: Container(
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: DbRadius.rMd,
                border: Border.all(color: c.border),
              ),
              child: TextField(
                controller: _titleController,
                style: DbType.body.copyWith(color: c.text),
                decoration: InputDecoration(
                  hintText: 'Group name',
                  hintStyle: DbType.body.copyWith(color: c.textFaint),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: DbSpace.x4, vertical: DbSpace.x3),
                ),
              ),
            ),
          ),
          if (_selected.isNotEmpty)
            SizedBox(
              height: 56,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: DbSpace.x4),
                scrollDirection: Axis.horizontal,
                children: _selected.values.map((u) {
                  final name = (u['username'] ?? 'User').toString();
                  return Padding(
                    padding: const EdgeInsets.only(right: DbSpace.x2),
                    child: Container(
                      padding: const EdgeInsets.only(
                          left: 4, right: DbSpace.x3, top: 4, bottom: 4),
                      decoration: BoxDecoration(
                        color: c.primarySubtle,
                        borderRadius: DbRadius.rPill,
                        border: Border.all(color: c.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ChatAvatar(name: name, size: 26),
                          const SizedBox(width: DbSpace.x2),
                          Text(name, style: DbType.caption.copyWith(color: c.text, fontWeight: FontWeight.w600)),
                          const SizedBox(width: DbSpace.x1),
                          InkWell(
                            onTap: () => _toggle(u),
                            borderRadius: DbRadius.rPill,
                            child: Icon(LucideIcons.x, size: 15, color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DbSpace.x4),
            child: Container(
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: DbRadius.rMd,
                border: Border.all(color: c.border),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearch,
                style: DbType.body.copyWith(color: c.text),
                decoration: InputDecoration(
                  hintText: 'Add members…',
                  hintStyle: DbType.body.copyWith(color: c.textFaint),
                  prefixIcon: Icon(LucideIcons.search, size: 19, color: c.textMuted),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: DbSpace.x3),
                ),
              ),
            ),
          ),
          const SizedBox(height: DbSpace.x2),
          Expanded(
            child: _results.isEmpty
                ? DbEmptyState(
              icon: LucideIcons.userPlus,
              title: 'Add people to your group',
              body: 'Search by name or email above.',
            )
                : ListView.separated(
              itemCount: _results.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: c.border),
              itemBuilder: (context, i) {
                final u = _results[i];
                final id = (u['id'] as num).toInt();
                final name = (u['username'] ?? 'User').toString();
                final email = (u['email'] ?? '').toString();
                final isSel = _selected.containsKey(id);
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _toggle(u),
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
                                if (email.isNotEmpty)
                                  Text(email,
                                      style: DbType.caption.copyWith(color: c.textMuted)),
                              ],
                            ),
                          ),
                          Icon(
                            isSel ? LucideIcons.checkCircle : LucideIcons.circle,
                            color: isSel ? c.primary : c.textFaint,
                            fill: isSel ? 1 : 0,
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