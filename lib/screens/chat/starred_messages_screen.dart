import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../models/chat.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/db/db.dart';

class StarredMessagesScreen extends StatefulWidget {
  const StarredMessagesScreen({super.key});
  @override
  State<StarredMessagesScreen> createState() => _StarredMessagesScreenState();
}

class _StarredMessagesScreenState extends State<StarredMessagesScreen> {
  List<StarredMessage> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final chat = context.read<ChatProvider>();
    final r = await chat.loadStarred();
    if (mounted) {
      setState(() {
        _items = r;
        _loading = false;
      });
    }
  }

  Future<void> _unstar(StarredMessage m) async {
    final chat = context.read<ChatProvider>();
    await chat.starMessage(m.id, false);
    setState(() => _items.removeWhere((x) => x.id == m.id));
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: const Text('Starred messages')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6))
          : _items.isEmpty
          ? DbEmptyState(
        icon: LucideIcons.star,
        title: 'No starred messages',
        body: 'Long-press a message in any chat and tap Star to save it here.',
      )
          : RefreshIndicator(
        onRefresh: _load,
        color: c.primary,
        child: ListView.separated(
          itemCount: _items.length,
          separatorBuilder: (_, __) => Divider(height: 1, color: c.border),
          itemBuilder: (context, i) {
            final m = _items[i];
            final name = m.conversationTitle ?? 'Chat';
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Navigator.pushNamed(
                  context,
                  '/chat/thread',
                  arguments: {'chatId': m.conversationId, 'messageId': m.id},
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: DbSpace.x5, vertical: DbSpace.x3),
                  child: Row(
                    children: [
                      ChatAvatar(
                        name: name,
                        isGroup: m.conversationType == 'group',
                        size: 40,
                      ),
                      const SizedBox(width: DbSpace.x3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              m.body.isEmpty ? 'Attachment' : m.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: DbType.body.copyWith(color: c.text),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$name · ${m.senderUsername}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DbType.caption.copyWith(color: c.textMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(LucideIcons.star, color: c.primary, fill: 1, size: 20),
                        onPressed: () => _unstar(m),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}