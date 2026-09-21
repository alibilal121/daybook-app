import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../models/chat.dart';
import '../../providers/chat_provider.dart';
import 'chat_avatar.dart';

Future<Conversation?> showChatPicker(BuildContext context) {
  return showModalBottomSheet<Conversation>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const ChatPickerSheet(),
  );
}

class ChatPickerSheet extends StatefulWidget {
  const ChatPickerSheet({super.key});
  @override
  State<ChatPickerSheet> createState() => _ChatPickerSheetState();
}

class _ChatPickerSheetState extends State<ChatPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(LucideIcons.forward, size: 20),
                  const SizedBox(width: 8),
                  const Text('Forward to...',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(LucideIcons.x),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search conversations',
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Consumer<ChatProvider>(
                builder: (context, chat, _) {
                  final list = chat.conversations.where((c) {
                    if (_query.trim().isEmpty) return true;
                    final name = c.displayName(myId: chat.myUserId);
                    return name
                        .toLowerCase()
                        .contains(_query.trim().toLowerCase());
                  }).toList();

                  if (list.isEmpty) {
                    return const Center(child: Text('No conversations found'));
                  }

                  return ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final c = list[i];
                      final name = c.displayName(myId: chat.myUserId);
                      return ListTile(
                        leading: ChatAvatar(
                          name: name,
                          isGroup: c.isGroup,
                          avatarUrl: c.avatar,
                        ),
                        title: Text(name,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          c.isGroup
                              ? '${c.participants.length} members'
                              : 'Direct message',
                          style: const TextStyle(fontSize: 12),
                        ),
                        onTap: () => Navigator.pop(context, c),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
