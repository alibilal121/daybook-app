import 'dart:async';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../core/network/connectivity_service.dart';
import '../../models/chat.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/chat/chat_avatar.dart';
import '../../widgets/db/db.dart';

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
  int _searchSeq = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    if (q.trim().length < 2) {
      _searchSeq++;
      setState(() {
        _hits = [];
        _searched = false;
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _runSearch(q));
  }

  Future<void> _runSearch(String q) async {
    final seq = ++_searchSeq;
    setState(() => _loading = true);
    final chat = context.read<ChatProvider>();
    final r = await chat.searchMessages(q);
    // Drop stale responses: a faster later request may have already
    // landed while this one was still in flight.
    if (mounted && seq == _searchSeq) {
      setState(() {
        _hits = r;
        _loading = false;
        _searched = true;
      });
    }
  }

  void _retry() {
    _debounce?.cancel();
    final q = _controller.text;
    if (q.trim().length < 2) return;
    _runSearch(q);
  }

  String _attachmentLabel(String? type) {
    switch (type) {
      case 'image':
        return context.t('auto.photo');
      case 'audio':
        return context.t('auto.voice_message');
      case 'result':
        return context.t('auto.shared_result');
      case 'file':
        return context.t('auto.file');
      default:
        return context.t('auto.message');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        titleSpacing: DbSpace.x2,
        title: Container(
          height: 40,
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            borderRadius: DbRadius.rMd,
            border: Border.all(color: c.border),
          ),
          child: TextField(
            controller: _controller,
            onChanged: _onSearch,
            autofocus: true,
            style: DbType.body.copyWith(color: c.text),
            decoration: InputDecoration(
              hintText: context.t('chat.searchPlaceholder'),
              hintStyle: DbType.body.copyWith(color: c.textFaint),
              prefixIcon: Icon(LucideIcons.search, size: 19, color: c.textMuted),
              border: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: DbSpace.x2 + 2),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (_loading)
            LinearProgressIndicator(
              minHeight: 2,
              backgroundColor: c.surfaceAlt,
              valueColor: AlwaysStoppedAnimation(c.primary),
            ),
          Expanded(
            child: !_searched
                ? DbEmptyState(
              icon: LucideIcons.search,
              title: context.t('chat.searchYourMessages'),
              body: context.t('auto.type_at_least_2_characters_to_look_across_every_chat'),
            )
                : _hits.isEmpty
                ? (context.watch<ConnectivityService>().isOnline
                ? DbEmptyState(
              icon: LucideIcons.searchX,
              title: context.t('chat.noMessagesFound'),
              body: context.t('auto.try_a_different_word_or_phrase'),
            )
                : DbEmptyState(
              icon: LucideIcons.cloudOff,
              title: context.t('auto.couldnt_search'),
              body: context.t('auto.check_your_connection_and_try_again'),
              actionLabel: context.t('common.retry'),
              onAction: _retry,
            ))
                : ListView.separated(
              itemCount: _hits.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: c.border),
              itemBuilder: (context, i) {
                final h = _hits[i];
                final name = h.conversationTitle ?? context.t('chat.title');
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/chat/thread',
                      arguments: {
                        'chatId': h.conversationId,
                        'messageId': h.id,
                      },
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: DbSpace.x5, vertical: DbSpace.x3),
                      child: Row(
                        children: [
                          ChatAvatar(
                            name: name,
                            isGroup: h.conversationType == 'group',
                            size: 40,
                          ),
                          const SizedBox(width: DbSpace.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  h.body.isEmpty
                                      ? _attachmentLabel(h.attachmentType)
                                      : h.body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: DbType.body.copyWith(color: c.text),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$name · ${h.senderUsername}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DbType.caption.copyWith(color: c.textMuted),
                                ),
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