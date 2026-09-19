import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/chat.dart';

const _quickReactions = ['❤️', '👍', '😂', '😮', '😢', '🙏'];

class MessageBubble extends StatefulWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.showSender = false,
    this.onReply,
    this.onDelete,
    this.onReact,
    this.onForward,
    this.onPin,
    this.onStar,
    this.isStarred = false,
  });

  final ChatMessage message;
  final bool showSender;
  final VoidCallback? onReply;
  final VoidCallback? onDelete;
  final void Function(String emoji)? onReact;
  final VoidCallback? onForward;
  final VoidCallback? onPin;
  final VoidCallback? onStar;
  final bool isStarred;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;

  ChatMessage get message => widget.message;
  bool get showSender => widget.showSender;

  @override
  void initState() {
    super.initState();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggleAudio() async {
    try {
      if (_playing) {
        await _player.pause();
        setState(() => _playing = false);
      } else {
        await _player.play(UrlSource(message.attachmentUrl!));
        setState(() => _playing = true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Playback failed: $e')),
        );
      }
    }
  }

  String _fmtTime(DateTime d) {
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _showActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Quick reactions row
            SizedBox(
              height: 60,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: _quickReactions
                    .map((e) => Padding(
                          padding: const EdgeInsets.all(6),
                          child: InkWell(
                            onTap: () {
                              Navigator.pop(ctx);
                              widget.onReact?.call(e);
                            },
                            borderRadius: BorderRadius.circular(30),
                            child: Container(
                              width: 46,
                              height: 46,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                shape: BoxShape.circle,
                              ),
                              child:
                                  Text(e, style: const TextStyle(fontSize: 22)),
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('Reply'),
              onTap: () {
                Navigator.pop(ctx);
                widget.onReply?.call();
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy'),
              onTap: () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: message.body));
              },
            ),
            if (widget.onForward != null && !message.deleted)
              ListTile(
                leading: const Icon(Icons.forward),
                title: const Text('Forward'),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onForward?.call();
                },
              ),
            if (widget.onPin != null && !message.deleted)
              ListTile(
                leading: const Icon(Icons.push_pin_outlined),
                title: const Text('Pin'),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onPin?.call();
                },
              ),
            if (widget.onStar != null && !message.deleted)
              ListTile(
                leading: Icon(
                  widget.isStarred ? Icons.star : Icons.star_border,
                  color: widget.isStarred ? Colors.amber : null,
                ),
                title: Text(widget.isStarred ? 'Unstar' : 'Star'),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onStar?.call();
                },
              ),
            if (message.isMe && !message.deleted)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title:
                    const Text('Delete', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onDelete?.call();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // System messages (senderId == 0) render as centered italic
    if (message.senderId == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              message.body,
              style: TextStyle(
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
                color: theme.disabledColor,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final me = message.isMe;

    final bubbleColor = me
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest;
    final textColor =
        me ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface;

    final radius = BorderRadius.only(
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: Radius.circular(me ? 16 : 4),
      bottomRight: Radius.circular(me ? 4 : 16),
    );

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.deleted)
          Text(
            'Message deleted',
            style: TextStyle(
                fontStyle: FontStyle.italic,
                color: textColor.withValues(alpha: 0.6)),
          )
        else ...[
          if (message.replyTo != null)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: textColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border(
                  left: BorderSide(
                      color: me ? Colors.white70 : theme.colorScheme.primary,
                      width: 3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.replyTo!.senderUsername,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: textColor),
                  ),
                  Text(
                    message.replyTo!.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12, color: textColor.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
          if (message.isResult && message.metadata != null)
            _buildResultCard(theme, textColor)
          else if (message.hasAttachment && message.attachmentType == 'image')
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                message.attachmentUrl!,
                width: 220,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
              ),
            )
          else if (message.hasAttachment && message.attachmentType == 'audio')
            InkWell(
              onTap: _toggleAudio,
              borderRadius: BorderRadius.circular(20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _playing
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_fill,
                    color: textColor,
                    size: 32,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _playing ? 'Playing…' : 'Voice message',
                    style: TextStyle(color: textColor, fontSize: 13),
                  ),
                ],
              ),
            )
          else if (message.hasAttachment && message.attachmentType == 'file')
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.insert_drive_file, color: textColor, size: 20),
                const SizedBox(width: 6),
                Flexible(
                  child: Text('File',
                      style: TextStyle(color: textColor, fontSize: 13)),
                ),
              ],
            ),
          if (message.body.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                  top: message.hasAttachment || message.isResult ? 6 : 0),
              child: Text(
                message.body,
                style: TextStyle(color: textColor, fontSize: 15),
              ),
            ),
        ],
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              _fmtTime(message.createdAt),
              style: TextStyle(
                  color: textColor.withValues(alpha: 0.65), fontSize: 10),
            ),
            if (me) ...[
              const SizedBox(width: 4),
              Icon(
                message.readByUserIds.length > 1 ? Icons.done_all : Icons.done,
                size: 14,
                color: message.readByUserIds.length > 1
                    ? Colors.lightBlueAccent
                    : textColor.withValues(alpha: 0.65),
              ),
            ],
          ],
        ),
      ],
    );

    return GestureDetector(
      onLongPress: () => _showActions(context),
      child: Padding(
        padding: EdgeInsets.only(
          top: 4,
          bottom: 4,
          left: me ? 60 : 8,
          right: me ? 8 : 60,
        ),
        child: Column(
          crossAxisAlignment:
              me ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (showSender)
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 4),
                child: Text(
                  message.senderUsername,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            Row(
              mainAxisAlignment:
                  me ? MainAxisAlignment.end : MainAxisAlignment.start,
              children: [
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: bubbleColor,
                      borderRadius: radius,
                    ),
                    child: content,
                  ),
                ),
              ],
            ),
            if (message.reactions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 4,
                  children: message.reactions.entries.map((e) {
                    final count = e.value.length;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Text('${e.key} $count',
                          style: const TextStyle(fontSize: 12)),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(ThemeData theme, Color textColor) {
    final meta = message.metadata!;
    final kind = (meta['kind'] ?? 'result').toString();
    final title = (meta['title'] ?? 'Result').toString();
    final score = meta['score'];
    final total = meta['total'];

    return Container(
      width: 220,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                kind == 'quiz'
                    ? Icons.emoji_events
                    : kind == 'lesson'
                        ? Icons.menu_book
                        : kind == 'streak'
                            ? Icons.local_fire_department
                            : Icons.workspace_premium,
                size: 20,
                color: textColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  kind.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: textColor.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
                fontWeight: FontWeight.bold, color: textColor, fontSize: 14),
          ),
          if (score != null && total != null) ...[
            const SizedBox(height: 4),
            Text(
              '$score / $total',
              style: TextStyle(color: textColor, fontSize: 18),
            ),
          ],
        ],
      ),
    );
  }
}
