import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../widgets/db/db.dart';
import 'package:provider/provider.dart';

import '../../models/chat.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';

class ChatSearchScreen extends StatefulWidget {
  const ChatSearchScreen({super.key});
  @override
  State<ChatSearchScreen> createState() => _ChatSearchScreenState();
}

class _ChatSearchScreenState extends State<ChatSearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<MessageSearchHit> _hits = [];
  bool _loading = false;
  bool _searched = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (q.trim().length < 2) {
        setState(() {
          _hits = [];
          _searched = false;
        });
        return;
      }
      setState(() => _loading = true);
      final chat = context.read<ChatProvider>();
      final r = await chat.searchMessages(q);
      if (mounted) {
        setState(() {
          _hits = r;
          _loading = false;
          _searched = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          onChanged: _onSearch,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search messages…',
            border: InputBorder.none,
          ),
        ),
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(),
          Expanded(
            child: !_searched
                ? const Center(child: Text('Type to search messages'))
                : _hits.isEmpty
                    ? const Center(child: Text('No messages found'))
                    : ListView.separated(
                        itemCount: _hits.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final h = _hits[i];
                          final name = h.conversationTitle ?? 'Chat';
                          return ListTile(
                            leading: ChatAvatar(
                              name: name,
                              isGroup: h.conversationType == 'group',
                            ),
                            title: Text(
                              h.body.isEmpty
                                  ? (_attachmentLabel(h.attachmentType))
                                  : h.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '$name · ${h.senderUsername}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/chat/thread',
                              arguments: {
                                'chatId': h.conversationId,
                                'messageId': h.id,
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  String _attachmentLabel(String? type) {
    switch (type) {
      case 'image':
        return '📷 Photo';
      case 'audio':
        return '🎤 Voice message';
      case 'result':
        return '🏆 Shared result';
      case 'file':
        return '📎 File';
      default:
        return 'Message';
    }
  }
}
