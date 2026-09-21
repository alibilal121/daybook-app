import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../models/chat.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';
import 'package:provider/provider.dart';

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
    return Scaffold(
      appBar: AppBar(title: const Text('Starred messages')),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6))
          : _items.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No starred messages.\nLong-press a message in any chat and tap Star to save it here.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final m = _items[i];
                      final name = m.conversationTitle ?? 'Chat';
                      return ListTile(
                        leading: ChatAvatar(
                          name: name,
                          isGroup: m.conversationType == 'group',
                        ),
                        title: Text(
                          m.body.isEmpty ? '📎 Attachment' : m.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text('$name · ${m.senderUsername}'),
                        trailing: IconButton(
                          icon: const Icon(LucideIcons.star, color: Colors.amber),
                          onPressed: () => _unstar(m),
                        ),
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/chat/thread',
                          arguments: {
                            'chatId': m.conversationId,
                            'messageId': m.id,
                          },
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
