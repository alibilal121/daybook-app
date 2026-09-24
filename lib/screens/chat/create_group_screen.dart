import 'dart:async';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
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
  bool _searching = false;
  int _searchSeq = 0;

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

  void _toggle(Map<String, dynamic> user) {
    final idRaw = user['id'];
    if (idRaw is! num) return;
    final id = idRaw.toInt();
    setState(() {
      if (_selected.containsKey(id)) {
        _selected.remove(id);
      } else {
        _selected[id] = user;
      }
    });
  }

  Future<void> _create() async {
    if (_creating) return;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t('auto.group_needs_a_title'))));
      return;
    }
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t('auto.add_at_least_one_member'))));
      return;
    }
    setState(() => _creating = true);
    final chat = context.read<ChatProvider>();
    final conv = await chat.createGroup(title, _selected.keys.toList());
    if (!mounted) return;
    setState(() => _creating = false);
    if (conv != null) {
      Navigator.pushReplacementNamed(context, '/chat/thread', arguments: {'chatId': conv.id});
    } else {
      // Keep the title and selected members intact so the user can just
      // retry instead of re-entering everything.
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t('auto.couldnt_create_group_try_again'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(context.t('auto.new_group')),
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
                child: Text(context.t('chat.create'),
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
                  hintText: context.t('chat.groupName'),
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
                  final name = (u['username'] ?? context.t('profile.user')).toString();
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
                  hintText: context.t('auto.add_members'),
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
          const SizedBox(height: DbSpace.x2),
          Expanded(
            child: _results.isEmpty
                ? DbEmptyState(
              icon: LucideIcons.userPlus,
              title: context.t('auto.add_people_to_your_group'),
              body: context.t('auto.search_by_name_or_email_above'),
            )
                : ListView.separated(
              itemCount: _results.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: c.border),
              itemBuilder: (context, i) {
                final u = _results[i];
                final idRaw = u['id'];
                if (idRaw is! num) return const SizedBox.shrink();
                final id = idRaw.toInt();
                final name = (u['username'] ?? context.t('profile.user')).toString();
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