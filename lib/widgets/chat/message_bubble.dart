import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/chat.dart';
import '../db/db.dart';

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

  // ═══════════════════════════════════════════════════════════════════
  //  Long-press actions sheet
  // ═══════════════════════════════════════════════════════════════════
  void _showActions(BuildContext context) {
    final c = DbColors.of(context);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Quick reactions
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DbSpace.x3, DbSpace.x4, DbSpace.x3, DbSpace.x3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: _quickReactions.map((e) {
                  return InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      widget.onReact?.call(e);
                    },
                    borderRadius: DbRadius.rPill,
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.surfaceAlt,
                        shape: BoxShape.circle,
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                }).toList(),
              ),
            ),
            Divider(height: 1, color: c.border),

            _ActionRow(
              icon: LucideIcons.reply,
              label: 'Reply',
              palette: c,
              onTap: () {
                Navigator.pop(ctx);
                widget.onReply?.call();
              },
            ),
            _ActionRow(
              icon: LucideIcons.copy,
              label: 'Copy',
              palette: c,
              onTap: () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: message.body));
              },
            ),
            if (widget.onForward != null && !message.deleted)
              _ActionRow(
                icon: LucideIcons.forward,
                label: 'Forward',
                palette: c,
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onForward?.call();
                },
              ),
            if (widget.onPin != null && !message.deleted)
              _ActionRow(
                icon: LucideIcons.pin,
                label: 'Pin',
                palette: c,
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onPin?.call();
                },
              ),
            if (widget.onStar != null && !message.deleted)
              _ActionRow(
                icon: widget.isStarred ? LucideIcons.star : LucideIcons.star,
                iconColor: widget.isStarred ? c.accent : null,
                label: widget.isStarred ? 'Unstar' : 'Star',
                palette: c,
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onStar?.call();
                },
              ),
            if (message.isMe && !message.deleted)
              _ActionRow(
                icon: LucideIcons.trash2,
                label: 'Delete',
                destructive: true,
                palette: c,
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

  // ═══════════════════════════════════════════════════════════════════
  //  Build
  // ═══════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    // System message — centered pill
    if (message.senderId == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: DbSpace.x2),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: DbSpace.x3, vertical: DbSpace.x1 + 2),
            decoration: BoxDecoration(
              color: c.surfaceAlt,
              borderRadius: DbRadius.rPill,
            ),
            child: Text(
              message.body,
              style: DbType.caption.copyWith(
                color: c.textMuted,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final me = message.isMe;

    // Colors
    final bubbleColor = me ? c.primarySubtle : c.surface;
    final borderColor = me ? c.primarySubtle : c.border;
    final textColor = c.text;
    final mutedColor = c.textMuted;

    // Modern shape: rounded with one tapered corner for the "tail"
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(me ? 18 : 4),
      bottomRight: Radius.circular(me ? 4 : 18),
    );

    // ── Content ──
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.deleted)
          Text(
            'Message deleted',
            style: DbType.body.copyWith(
              color: mutedColor,
              fontStyle: FontStyle.italic,
            ),
          )
        else ...[
          // Reply preview
          if (message.replyTo != null)
            Container(
              margin: const EdgeInsets.only(bottom: DbSpace.x2),
              padding: const EdgeInsets.symmetric(
                  horizontal: DbSpace.x3, vertical: DbSpace.x2),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: DbRadius.rMd,
                border: Border(
                  left: BorderSide(color: c.primary, width: 3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.replyTo!.senderUsername,
                    style: DbType.label.copyWith(color: c.primary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message.replyTo!.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),

          // Attachments
          if (message.isResult && message.metadata != null)
            _buildResultCard(c, textColor)
          else if (message.hasAttachment && message.attachmentType == 'image')
            ClipRRect(
              borderRadius: DbRadius.rMd,
              child: Image.network(
                message.attachmentUrl!,
                width: 240,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 240,
                  height: 160,
                  alignment: Alignment.center,
                  color: c.surfaceAlt,
                  child: Icon(LucideIcons.imageOff,
                      size: 28, color: c.textFaint),
                ),
              ),
            )
          else if (message.hasAttachment && message.attachmentType == 'audio')
            InkWell(
              onTap: _toggleAudio,
              borderRadius: DbRadius.rPill,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: DbSpace.x3, vertical: DbSpace.x2),
                decoration: BoxDecoration(
                  color: me
                      ? c.primary.withValues(alpha: 0.12)
                      : c.surfaceAlt,
                  borderRadius: DbRadius.rPill,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _playing
                          ? LucideIcons.circlePause
                          : LucideIcons.circlePlay,
                      color: c.primary,
                      size: 32,
                    ),
                    const SizedBox(width: DbSpace.x2),
                    Text(
                      _playing ? 'Playing…' : 'Voice message',
                      style: DbType.body.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (message.hasAttachment && message.attachmentType == 'file')
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: DbSpace.x3, vertical: DbSpace.x2),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: DbRadius.rMd,
                border: Border.all(color: c.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.fileText,
                      color: c.textMuted, size: 20),
                  const SizedBox(width: DbSpace.x2),
                  Flexible(
                    child: Text('Attached file',
                        style: DbType.caption.copyWith(color: c.textMuted)),
                  ),
                ],
              ),
            ),

          // Body text
          if (message.body.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                top: message.hasAttachment || message.isResult
                    ? DbSpace.x2
                    : 0,
              ),
              child: Text(
                message.body,
                style: DbType.bodyLg.copyWith(
                  color: textColor,
                  fontSize: 15,
                ),
              ),
            ),
        ],

        // ── Footer: time + read receipt ──
        const SizedBox(height: DbSpace.x1 + 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (widget.isStarred) ...[
              Icon(LucideIcons.star,
                  size: 12, color: c.accent),
              const SizedBox(width: 4),
            ],
            Text(
              _fmtTime(message.createdAt),
              style: DbType.label.copyWith(
                color: mutedColor,
                fontSize: 10,
                letterSpacing: 0.3,
              ),
            ),
            if (me) ...[
              const SizedBox(width: 4),
              Icon(
                message.readByUserIds.length > 1
                    ? LucideIcons.checkCheck
                    : LucideIcons.check,
                size: 14,
                color: message.readByUserIds.length > 1
                    ? c.info
                    : mutedColor,
              ),
            ],
          ],
        ),
      ],
    );

    // ── Wrapped bubble ──
    return GestureDetector(
      onLongPress: () => _showActions(context),
      child: Padding(
        padding: EdgeInsets.only(
          top: DbSpace.x1,
          bottom: DbSpace.x1,
          left: me ? 60 : 0,
          right: me ? 0 : 60,
        ),
        child: Column(
          crossAxisAlignment:
              me ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (showSender)
              Padding(
                padding: const EdgeInsets.only(
                    left: DbSpace.x1, bottom: DbSpace.x1),
                child: Text(
                  message.senderUsername,
                  style: DbType.label.copyWith(
                    color: c.primary,
                    fontSize: 11,
                  ),
                ),
              ),
            Row(
              mainAxisAlignment:
                  me ? MainAxisAlignment.end : MainAxisAlignment.start,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DbSpace.x3 + 2,
                      vertical: DbSpace.x2 + 2,
                    ),
                    decoration: BoxDecoration(
                      color: bubbleColor,
                      borderRadius: radius,
                      border: me ? null : Border.all(color: borderColor),
                    ),
                    child: content,
                  ),
                ),
              ],
            ),

            // Reactions row
            if (message.reactions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: DbSpace.x1),
                child: Wrap(
                  spacing: 4,
                  children: message.reactions.entries.map((e) {
                    final count = e.value.length;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: DbSpace.x2, vertical: 3),
                      decoration: BoxDecoration(
                        color: c.surfaceAlt,
                        borderRadius: DbRadius.rPill,
                        border: Border.all(color: c.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(e.key, style: const TextStyle(fontSize: 13)),
                          if (count > 1) ...[
                            const SizedBox(width: 3),
                            Text('$count',
                                style: DbType.label.copyWith(
                                  color: c.textMuted,
                                  fontSize: 11,
                                )),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  //  Result card (shared quiz / lesson / streak)
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildResultCard(DbColors c, Color textColor) {
    final meta = message.metadata!;
    final kind = (meta['kind'] ?? 'result').toString();
    final title = (meta['title'] ?? 'Result').toString();
    final score = meta['score'];
    final total = meta['total'];

    final icon = switch (kind) {
      'quiz'   => LucideIcons.trophy,
      'lesson' => LucideIcons.bookOpen,
      'streak' => LucideIcons.flame,
      _        => LucideIcons.award,
    };
    final accent = switch (kind) {
      'quiz'   => c.accent,
      'lesson' => c.primary,
      'streak' => const Color(0xFFF97316),
      _        => c.info,
    };

    return Container(
      width: 240,
      padding: const EdgeInsets.all(DbSpace.x4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: DbRadius.rMd,
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: DbRadius.rSm,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 16, color: accent),
              ),
              const SizedBox(width: DbSpace.x2),
              Expanded(
                child: Text(
                  kind.toUpperCase(),
                  style: DbType.label.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: DbSpace.x3),
          Text(
            title,
            style: DbType.title.copyWith(color: textColor),
          ),
          if (score != null && total != null) ...[
            const SizedBox(height: DbSpace.x2),
            Text(
              '$score / $total',
              style: DbType.display.copyWith(
                color: accent,
                fontSize: 22,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Action row for the long-press sheet
// ═══════════════════════════════════════════════════════════════════
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
    this.iconColor,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final DbColors palette;
  final VoidCallback onTap;
  final Color? iconColor;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    final fg = destructive ? c.danger : c.text;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x5,
            vertical: DbSpace.x3 + 2,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: iconColor ?? c.textMuted),
              const SizedBox(width: DbSpace.x4),
              Text(
                label,
                style: DbType.bodyLg.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
