import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../models/chat.dart';
import '../../providers/chat_provider.dart';
import '../db/db.dart';
import '../../core/i18n/l10n.dart';
import 'chat_avatar.dart';

Future<Conversation?> showChatPicker(BuildContext context) {
  final c = DbColors.of(context);
  return showModalBottomSheet<Conversation>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18.0)),
    ),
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
    final c = DbColors.of(context);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(DbSpace.x5, DbSpace.x1, DbSpace.x3, DbSpace.x3),
              child: Row(
                children: [
                  Icon(LucideIcons.forward, size: 20, color: c.textMuted),
                  const SizedBox(width: DbSpace.x2),
                  Text(context.t('auto.forward_to'), style: DbType.titleLg.copyWith(color: c.text)),
                  const Spacer(),
                  IconButton(
                    icon: Icon(LucideIcons.x, color: c.textMuted),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5),
              child: Container(
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: DbRadius.rMd,
                  border: Border.all(color: c.border),
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: DbType.body.copyWith(color: c.text),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: context.t('auto.search_conversations'),
                    hintStyle: DbType.body.copyWith(color: c.textFaint),
                    prefixIcon: Icon(LucideIcons.search, size: 19, color: c.textMuted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: DbSpace.x3),
                  ),
                ),
              ),
            ),
            const SizedBox(height: DbSpace.x3),
            Divider(height: 1, color: c.border),
            Expanded(
              child: Consumer<ChatProvider>(
                builder: (context, chat, _) {
                  final list = chat.conversations.where((c) {
                    if (_query.trim().isEmpty) return true;
                    final name = c.displayName(myId: chat.myUserId);
                    return name.toLowerCase().contains(_query.trim().toLowerCase());
                  }).toList();

                  if (list.isEmpty) {
                    return DbEmptyState(
                      icon: LucideIcons.messageCircle,
                      title: context.t('auto.no_conversations_found'),
                      body: context.t('auto.try_a_different_name'),
                    );
                  }

                  return ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: c.border),
                    itemBuilder: (context, i) {
                      final conv = list[i];
                      final name = conv.displayName(myId: chat.myUserId);
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => Navigator.pop(context, conv),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: DbSpace.x5, vertical: DbSpace.x3),
                            child: Row(
                              children: [
                                ChatAvatar(
                                  name: name,
                                  isGroup: conv.isGroup,
                                  avatarUrl: conv.avatar,
                                  size: 40,
                                ),
                                const SizedBox(width: DbSpace.x3),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: DbType.title.copyWith(color: c.text),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        conv.isGroup
                                            ? context.t('chat.members', {'n': (conv.participants.length).toString()})
                                            : context.t('auto.direct_message'),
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