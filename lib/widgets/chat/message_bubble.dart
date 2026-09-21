import 'package:audioplayers/audioplayers.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/chat.dart';
import '../db/db.dart';
import 'chat_avatar.dart';

const _quickReactions = ['❤️', '👍', '😂', '😮', '😢', '🙏'];

class MessageBubble extends StatefulWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.showSender = false,
    this.isGroupChat = false,
    this.showAvatar = false,
    this.avatarUrl,
    this.isFirstInGroup = true,
    this.isLastInGroup = true,
    this.onReply,
    this.onDelete,
    this.onReact,
    this.onForward,
    this.onPin,
    this.onStar,
    this.isStarred = false,
  });

  final ChatMessage message;

  /// Show the sender's name above the bubble — only on the first bubble
  /// of a consecutive run from the same person.
  final bool showSender;

  /// Whether this thread is a group chat at all. Received bubbles in a
  /// group reserve a fixed gutter for an avatar even on messages that
  /// don't show one, so the bubble's leading edge never jumps as a run
  /// of messages plays out.
  final bool isGroupChat;

  /// Paint the small sender avatar in the gutter — only on the last
  /// bubble of a run, the way WhatsApp/Telegram anchor it to the
  /// bottom of a group rather than the top.
  final bool showAvatar;
  final String? avatarUrl;

  /// Position within a run of consecutive messages from one sender.
  /// Tightens vertical spacing and only gives the "tail" corner to the
  /// last bubble in the run.
  final bool isFirstInGroup;
  final bool isLastInGroup;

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

  static const double _avatarGutter = 26;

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

  void _openImage(String url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.of(ctx).pop(),
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4,
          child: Center(
            child: Image.network(url, fit: BoxFit.contain),
          ),
        ),
      ),
    );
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
      backgroundColor: c.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18.0)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Quick reactions
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DbSpace.x3, DbSpace.x1, DbSpace.x3, DbSpace.x3),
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
                      width: 46.0,
                      height: 46.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.surfaceAlt,
                        shape: BoxShape.circle,
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 21)),
                    ),
                  );
                }).toList(),
              ),
            ),
            Divider(height: 1.0, color: c.border),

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
                icon: LucideIcons.star,
                iconFill: widget.isStarred ? 1 : 0,
                iconColor: widget.isStarred ? c.primary : null,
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
            const SizedBox(height: DbSpace.x1),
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

    // System message — centered pill, unaffected by grouping.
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
    final bubbleColor = me ? c.primarySubtle : c.surface;
    final borderColor = me ? c.primarySubtle : c.border;
    final textColor = c.text;
    final mutedColor = c.textMuted;

    // The "tail" only belongs to the last bubble in a run — mid-run
    // bubbles get a uniform, slightly tighter radius on both sides so a
    // group of messages reads as one shape, not a stack of separate
    // ones. BorderRadiusDirectional so the tail lands on the correct
    // physical corner in RTL instead of staying pinned to the left.
    final radius = BorderRadiusDirectional.only(
      topStart: const Radius.circular(18),
      topEnd: const Radius.circular(18),
      bottomStart: Radius.circular(
        me ? 18 : (widget.isLastInGroup ? 4 : 18),
      ),
      bottomEnd: Radius.circular(
        me ? (widget.isLastInGroup ? 4 : 18) : 18,
      ),
    );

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
          if (message.replyTo != null)
            Container(
              margin: const EdgeInsets.only(bottom: DbSpace.x2),
              padding: const EdgeInsets.symmetric(
                  horizontal: DbSpace.x3, vertical: DbSpace.x2),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: DbRadius.rMd,
                border: BorderDirectional(
                  start: BorderSide(color: c.primary, width: 3.0),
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
                  const SizedBox(height: 2.0),
                  Text(
                    message.replyTo!.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),

          if (message.isResult && message.metadata != null)
            _buildResultCard(c, textColor)
          else if (message.hasAttachment && message.attachmentType == 'image')
            GestureDetector(
              onTap: () => _openImage(message.attachmentUrl!),
              child: ClipRRect(
                borderRadius: DbRadius.rMd,
                child: Image.network(
                  message.attachmentUrl!,
                  width: 240.0,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 240.0,
                    height: 160.0,
                    alignment: Alignment.center,
                    color: c.surfaceAlt,
                    child: Icon(LucideIcons.imageOff,
                        size: 28.0, color: c.textFaint),
                  ),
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
                    color: me ? c.primary.withValues(alpha: 0.12) : c.surfaceAlt,
                    borderRadius: DbRadius.rPill,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _playing ? LucideIcons.circlePause : LucideIcons.circlePlay,
                        color: c.primary,
                        size: 32.0,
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
                      Icon(LucideIcons.fileText, color: c.textMuted, size: 20.0),
                      const SizedBox(width: DbSpace.x2),
                      Flexible(
                        child: Text('Attached file',
                            style: DbType.caption.copyWith(color: c.textMuted)),
                      ),
                    ],
                  ),
                ),

          if (message.body.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                top: message.hasAttachment || message.isResult
                    ? DbSpace.x2
                    : 0,
              ),
              child: Text(
                message.body,
                style: DbType.bodyLg.copyWith(color: textColor, fontSize: 15),
              ),
            ),
        ],

        const SizedBox(height: DbSpace.x1 + 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (widget.isStarred) ...[
              Icon(LucideIcons.star, size: 12.0, color: c.primary, fill: 1),
              const SizedBox(width: 4.0),
            ],
            Text(
              _fmtTime(message.createdAt),
              style: DbType.label.copyWith(
                color: mutedColor,
                fontSize: 10,
                letterSpacing: 0.3,
              ),
            ),
            if (me && message.isPending) ...[
              const SizedBox(width: 4.0),
              Icon(LucideIcons.clock, size: 12.0, color: mutedColor),
            ] else if (me && message.isFailed) ...[
              const SizedBox(width: 4.0),
              Icon(LucideIcons.alertCircle, size: 12.0, color: c.danger),
            ] else if (me) ...[
              const SizedBox(width: 4.0),
              Icon(
                message.readByUserIds.length > 1
                    ? LucideIcons.checkCheck
                    : LucideIcons.check,
                size: 14.0,
                color: message.readByUserIds.length > 1
                    ? c.info
                    : mutedColor,
              ),
            ],
          ],
        ),
      ],
    );

    final bubbleContainer = Container(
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
    );

    // Received bubbles in a group chat reserve a fixed gutter for the
    // sender's avatar — painted only on the last bubble of a run, but
    // the gutter itself stays put on every bubble so the row of
    // messages doesn't shift horizontally as a run plays out.
    Widget bubbleRow;
    if (!me && widget.isGroupChat) {
      bubbleRow = Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(
            width: _avatarGutter,
            child: widget.showAvatar
                ? ChatAvatar(
              name: message.senderUsername,
              avatarUrl: widget.avatarUrl,
              size: _avatarGutter,
            )
                : null,
          ),
          const SizedBox(width: DbSpace.x2),
          Flexible(child: bubbleContainer),
        ],
      );
    } else {
      bubbleRow = Row(
        mainAxisAlignment: me ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [Flexible(child: bubbleContainer)],
      );
    }

    return GestureDetector(
      onLongPress: () => _showActions(context),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          top: widget.isFirstInGroup ? DbSpace.x1 : 2,
          bottom: DbSpace.x1,
          start: me ? 60 : 0,
          end: me ? 0 : 60,
        ),
        child: Column(
          crossAxisAlignment:
          me ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (showSender)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: widget.isGroupChat ? _avatarGutter + DbSpace.x2 : DbSpace.x1,
                  bottom: DbSpace.x1,
                ),
                child: Text(
                  message.senderUsername,
                  style: DbType.label.copyWith(color: c.primary, fontSize: 11),
                ),
              ),
            bubbleRow,
            if (message.reactions.isNotEmpty)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  top: DbSpace.x1,
                  start: !me && widget.isGroupChat ? _avatarGutter + DbSpace.x2 : 0,
                ),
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
                            const SizedBox(width: 3.0),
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
  //
  //  `accent` (orange) is reserved app-wide for streak/XP, so only the
  //  streak kind uses it here — quiz and lesson get their own distinct
  //  but compliant colours instead of quietly borrowing accent too.
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildResultCard(DbColors c, Color textColor) {
    final meta = message.metadata!;
    final kind = (meta['kind'] ?? 'result').toString();
    final title = (meta['title'] ?? 'Result').toString();
    final score = meta['score'];
    final total = meta['total'];

    final icon = switch (kind) {
      'quiz' => LucideIcons.trophy,
      'lesson' => LucideIcons.bookOpen,
      'streak' => LucideIcons.flame,
      _ => LucideIcons.medal,
    };
    final tint = switch (kind) {
      'quiz' => c.info,
      'lesson' => c.primary,
      'streak' => c.accent,
      _ => c.primary,
    };

    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x4),
      radius: 12.0,
      color: c.surface,
      borderColor: c.border,
      child: SizedBox(
        width: 224.0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 28.0,
                  height: 28.0,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.14),
                    borderRadius: DbRadius.rSm,
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 16.0, color: tint, fill: 1),
                ),
                const SizedBox(width: DbSpace.x2),
                Expanded(
                  child: Text(
                    kind[0].toUpperCase() + kind.substring(1),
                    style: DbType.label.copyWith(color: c.textMuted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: DbSpace.x3),
            Text(title, style: DbType.title.copyWith(color: textColor)),
            if (score != null && total != null) ...[
              const SizedBox(height: DbSpace.x2),
              Text(
                '$score / $total',
                style: DbType.display.copyWith(color: tint, fontSize: 22),
              ),
            ],
          ],
        ),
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
    this.iconFill = 0,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final DbColors palette;
  final VoidCallback onTap;
  final Color? iconColor;
  final int iconFill;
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
              Icon(
                icon,
                size: 20.0,
                color: destructive ? c.danger : (iconColor ?? c.textMuted),
              ),
              const SizedBox(width: DbSpace.x4),
              Text(
                label,
                style: DbType.bodyLg.copyWith(color: fg, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}