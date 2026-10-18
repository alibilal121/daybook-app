import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../core/network/connectivity_service.dart';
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
  final Set<int> _unstarring = {};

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
    if (_unstarring.contains(m.id)) return;
    setState(() => _unstarring.add(m.id));
    final chat = context.read<ChatProvider>();
    final ok = await chat.starMessage(m.id, false);
    if (!mounted) return;
    setState(() {
      _unstarring.remove(m.id);
      if (ok) _items.removeWhere((x) => x.id == m.id);
    });
    if (!ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.t('auto.couldnt_unstar_message_try_again'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('chat.starredMessages'))),
      body: _loading
          ? const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6))
          : _items.isEmpty
          ? (context.watch<ConnectivityService>().isOnline
          ? DbEmptyState(
        icon: LucideIcons.star,
        title: context.t('chat.noStarredMessages'),
        body: context.t('ui.long_press_a_message_in_any_chat_and_tap_star_to_save_it_here'),
      )
          : DbEmptyState(
        icon: LucideIcons.cloudOff,
        title: context.t('ui.couldn_t_load_starred_messages'),
        body: context.t('auto.check_your_connection_and_try_again'),
        actionLabel: context.t('common.retry'),
        onAction: _load,
      ))
          : RefreshIndicator(
        onRefresh: _load,
        color: c.primary,
        child: ListView.separated(
          itemCount: _items.length,
          separatorBuilder: (_, __) => Divider(height: 1, color: c.border),
          itemBuilder: (context, i) {
            final m = _items[i];
            final name = m.conversationTitle ?? context.t('chat.title');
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
                              m.body.isEmpty ? context.t('auto.attachment') : m.body,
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
                        onPressed:
                            _unstarring.contains(m.id) ? null : () => _unstar(m),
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