import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/i18n/l10n.dart';
import '../../models/chat.dart';
import '../../providers/app_settings_provider.dart';
import 'package:provider/provider.dart';
import '../db/db.dart';
import 'chat_avatar.dart';
import 'journal_wallpaper.dart';

/// Read-only content: no media players, typing events, drafts, or read receipts.
class ChatConversationPreview extends StatelessWidget {
  const ChatConversationPreview({
    super.key,
    required this.name,
    required this.messages,
    required this.initialMessages,
    required this.fallback,
    required this.onOpen,
    this.avatarUrl,
    this.isGroup = false,
  });

  final String name;
  final String? avatarUrl;
  final bool isGroup;
  final Future<List<ChatMessage>> messages;
  final List<ChatMessage> initialMessages;
  final String fallback;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Material(
      color: c.bg,
      child: JournalWallpaper(
          child: Column(
        children: [
          Material(
            color: c.surface,
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(children: [
                  ChatAvatar(
                      name: name,
                      avatarUrl: avatarUrl,
                      isGroup: isGroup,
                      size: 32),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DbType.title.copyWith(color: c.text))),
                  Icon(LucideIcons.chevronRight, size: 18, color: c.textMuted),
                ]),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<ChatMessage>>(
              future: messages,
              initialData: initialMessages,
              builder: (context, snapshot) {
                final items = [...?snapshot.data]
                  ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
                if (items.isEmpty) {
                  return Center(
                      child: Padding(
                    padding: const EdgeInsets.all(DbSpace.x4),
                    child: snapshot.connectionState == ConnectionState.waiting
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: c.primary))
                        : Text(fallback,
                            maxLines: 3,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.body.copyWith(color: c.textMuted)),
                  ));
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(DbSpace.x3),
                  itemCount: items.length,
                  itemBuilder: (context, index) =>
                      ChatMessagePreview(message: items[index]),
                );
              },
            ),
          ),
        ],
      )),
    );
  }
}

class ChatMessagePreview extends StatelessWidget {
  const ChatMessagePreview({super.key, required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final body =
        message.deleted ? context.t('chat.messageDeleted') : message.body;
    final localTime = message.createdAt.toLocal();
    return Align(
      alignment: message.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: message.isMe ? c.primarySubtle : c.surface,
          borderRadius: DbRadius.rLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!message.deleted && message.hasAttachment)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Icon(
                    message.attachmentType == 'image'
                        ? LucideIcons.image
                        : message.attachmentType == 'audio'
                            ? LucideIcons.mic
                            : message.attachmentType == 'video'
                                ? LucideIcons.video
                                : LucideIcons.paperclip,
                    size: 22,
                    color: c.textMuted),
              ),
            if (body.isNotEmpty)
              Text(body,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  textDirection: RegExp(r'[\u0600-\u06FF]').hasMatch(body)
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  style: DbType.body.copyWith(color: c.text)),
            const SizedBox(height: 3),
            Text(
                MaterialLocalizations.of(context).formatTimeOfDay(
                    TimeOfDay.fromDateTime(localTime),
                    alwaysUse24HourFormat:
                        context.watch<AppSettingsProvider?>()?.is24HourTime ??
                            MediaQuery.alwaysUse24HourFormatOf(context)),
                style:
                    DbType.caption.copyWith(color: c.textFaint, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}
