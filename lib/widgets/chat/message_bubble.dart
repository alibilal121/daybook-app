import 'package:audioplayers/audioplayers.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../models/chat.dart';
import '../../core/i18n/l10n.dart';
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
    this.onRetry,
    this.isStarred = false,
    this.selectMode = false,
    this.selected = false,
    this.onToggleSelect,
    this.highlightQuery,
    this.otherParticipantIds = const [],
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

  /// Re-attempt sending — offered only on a failed (`status == 'failed'`)
  /// message of our own, tapping the bubble the way WhatsApp/Telegram let
  /// you tap a red "!" to resend.
  final VoidCallback? onRetry;
  final bool isStarred;
  final bool selectMode;
  final bool selected;
  final VoidCallback? onToggleSelect;

  /// Active in-chat search query — when this message's body matches, the
  /// matching substring is highlighted instead of hiding non-matches.
  final String? highlightQuery;

  /// Every OTHER participant's user id (never including the sender). The
  /// blue double-check only shows once each of these ids appears in
  /// [ChatMessage.readByUserIds] — a plain length check can't express
  /// "read by everyone else" once the sender's own id may or may not be
  /// in that list.
  final List<int> otherParticipantIds;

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

  void _openVideo(String url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (ctx) => _VideoPlayerDialog(url: url),
    );
  }

  String _fileName(String url) {
    final segments = Uri.tryParse(url)?.pathSegments ?? const <String>[];
    final name = segments.isNotEmpty ? segments.last : url.split('/').last;
    return Uri.decodeComponent(name.isEmpty ? url : name);
  }

  Future<void> _openFile(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not open file: $e')));
      }
    }
  }

  String _fmtTime(DateTime d) {
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  // Strong-directional RTL scripts (Arabic, Hebrew, and their extended
  // blocks). Mirrors the React design's `dir="auto"` on each bubble: the
  // ROW that positions the bubble (sent right / received left) is forced
  // LTR below regardless of app locale, but the text content within it
  // should still align to match its own script.
  static final RegExp _rtlChar = RegExp(
    r'[֑-߿‏יִ-﷽ﹰ-ﻼ]',
  );

  TextDirection _bodyDirection(String text) =>
      _rtlChar.hasMatch(text) ? TextDirection.rtl : TextDirection.ltr;

  // In-chat search: highlight the matching substring instead of hiding
  // non-matching messages, so results read like every other messenger's.
  Widget _buildBodyText(Color textColor) {
    final style = DbType.bodyLg
        .copyWith(color: textColor, fontSize: 14.5, height: 1.45);
    final query = widget.highlightQuery?.trim() ?? '';
    final direction = _bodyDirection(message.body);
    if (query.isEmpty) {
      return Text(message.body, textDirection: direction, style: style);
    }
    final lowerBody = message.body.toLowerCase();
    final lowerQuery = query.toLowerCase();
    if (!lowerBody.contains(lowerQuery)) {
      return Text(message.body, textDirection: direction, style: style);
    }
    final spans = <InlineSpan>[];
    var start = 0;
    while (true) {
      final idx = lowerBody.indexOf(lowerQuery, start);
      if (idx < 0) {
        spans.add(TextSpan(text: message.body.substring(start)));
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: message.body.substring(start, idx)));
      }
      spans.add(TextSpan(
        text: message.body.substring(idx, idx + query.length),
        style: const TextStyle(
          backgroundColor: Color(0xFFFDE68A),
          color: Color(0xFF10201C),
        ),
      ));
      start = idx + query.length;
    }
    return Text.rich(
      TextSpan(style: style, children: spans),
      textDirection: direction,
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  //  Long-press actions sheet
  // ═══════════════════════════════════════════════════════════════════
  void _showActions(BuildContext context) {
    HapticFeedback.mediumImpact();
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
              label: context.t('chat.reply'),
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
                label: context.t('chat.forward'),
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
                label: widget.isStarred ? context.t('chat.unstar') : 'Star',
                palette: c,
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onStar?.call();
                },
              ),
            if (message.isMe && !message.deleted)
              _ActionRow(
                icon: LucideIcons.trash2,
                label: context.t('chat.delete'),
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
    final failed = message.isFailed;
    final pending = message.isPending;
    final readByAll = widget.otherParticipantIds.isNotEmpty &&
        widget.otherParticipantIds.every(message.readByUserIds.contains);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bubbleColor = failed
        ? c.danger.withValues(alpha: 0.08)
        : (me ? Colors.transparent : c.surface);
    final bubbleGradient = (me && !failed)
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF005C4B), Color(0xFF004A3D)]
                : const [Color(0xFFD9FDD3), Color(0xFFC8F5C0)],
          )
        : null;
    final bubbleShadow = (me && !failed && !isDark)
        ? <BoxShadow>[
            const BoxShadow(
              color: Color(0x0F10201C),
              blurRadius: 1,
              offset: Offset(0, 1),
            ),
          ]
        : null;
    final borderColor = failed
        ? c.danger.withValues(alpha: 0.4)
        : (me ? Colors.transparent : c.border);
    final textColor = c.text;
    final mutedColor = c.textMuted;

    // The "tail" only belongs to the last bubble in a run — mid-run
    // bubbles get a uniform, slightly tighter radius on both sides so a
    // group of messages reads as one shape, not a stack of separate
    // ones. BorderRadiusDirectional so the tail lands on the correct
    // physical corner in RTL instead of staying pinned to the left.
    // Matches React: sameSender → rounded-2xl; first-of-run gets the tail.
    //   me  → sharp topEnd   (right corner)
    //   you → sharp topStart (left corner)
    final radius = BorderRadiusDirectional.only(
      topStart: Radius.circular(
        me ? 16 : (widget.isFirstInGroup ? 4 : 16),
      ),
      topEnd: Radius.circular(
        me ? (widget.isFirstInGroup ? 4 : 16) : 16,
      ),
      bottomStart: const Radius.circular(16),
      bottomEnd: const Radius.circular(16),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.deleted)
          Text(
            context.t('chat.messageDeleted'),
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
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 240,
                    maxHeight: 280,
                    minWidth: 120,
                  ),
                  child: Image.network(
                    message.attachmentUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 200.0,
                      height: 130.0,
                      alignment: Alignment.center,
                      color: c.surfaceAlt,
                      child: Icon(LucideIcons.imageOff,
                          size: 24.0, color: c.textFaint),
                    ),
                  ),
                ),
              ),
            )
          else if (message.hasAttachment && message.attachmentType == 'video')
            GestureDetector(
              onTap: () => _openVideo(message.attachmentUrl!),
              child: ClipRRect(
                borderRadius: DbRadius.rMd,
                child: Container(
                  width: 240.0,
                  height: 160.0,
                  color: Colors.black87,
                  alignment: Alignment.center,
                  child: Container(
                    width: 48.0,
                    height: 48.0,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      LucideIcons.play,
                      color: Colors.white,
                      size: 22.0,
                    ),
                  ),
                ),
              ),
            )
          else if (message.hasAttachment && message.attachmentType == 'audio')
            InkWell(
              onTap: _toggleAudio,
              borderRadius: DbRadius.rPill,
              child: Container(
                constraints: const BoxConstraints(minWidth: 180, maxWidth: 220),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: me ? c.primary.withValues(alpha: 0.10) : c.surfaceAlt,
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
                      size: 24.0,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(12, (i) {
                          final h = 4.0 + ((i * 3) % 10);
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1),
                            child: Container(
                              width: 2,
                              height: h,
                              decoration: BoxDecoration(
                                color: c.primary.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(1),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      LucideIcons.mic,
                      color: c.primary.withValues(alpha: 0.7),
                      size: 14.0,
                    ),
                  ],
                ),
              ),
            )
          else if (message.hasAttachment && message.attachmentType == 'file')
            InkWell(
              onTap: () => _openFile(message.attachmentUrl!),
              borderRadius: DbRadius.rMd,
              child: Container(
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
                      child: Text(
                        _fileName(message.attachmentUrl!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DbType.caption.copyWith(color: c.textMuted),
                      ),
                    ),
                    const SizedBox(width: DbSpace.x2),
                    Icon(LucideIcons.download, color: c.textFaint, size: 15.0),
                  ],
                ),
              ),
            ),
          if (message.body.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                top: message.hasAttachment || message.isResult ? DbSpace.x2 : 0,
              ),
              child: _buildBodyText(textColor),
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
                fontSize: 11,
                letterSpacing: 0.3,
              ),
            ),
            if (me && message.isPending) ...[
              const SizedBox(width: 4.0),
              Icon(LucideIcons.clock, size: 12.0, color: mutedColor),
            ] else if (me && message.isFailed) ...[
              const SizedBox(width: 4.0),
              Icon(LucideIcons.alertCircle, size: 12.0, color: c.danger),
              const SizedBox(width: 3.0),
              Text(
                'Tap to retry',
                style: DbType.label.copyWith(
                  color: c.danger,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ] else if (me) ...[
              const SizedBox(width: 4.0),
              Icon(
                readByAll ? LucideIcons.checkCheck : LucideIcons.check,
                size: 14.0,
                color: readByAll ? c.info : mutedColor,
              ),
            ],
          ],
        ),
      ],
    );

    // Match React: max-w-[min(78%,560px)]
    final maxW = (MediaQuery.of(context).size.width * 0.78).clamp(0.0, 560.0);
    final bubbleContainer = Container(
      constraints: BoxConstraints(maxWidth: maxW),
      padding: EdgeInsets.fromLTRB(
        DbSpace.x3,
        DbSpace.x2,
        DbSpace.x3,
        message.reactions.isNotEmpty ? DbSpace.x3 + 2 : 6,
      ),
      decoration: BoxDecoration(
        color: bubbleGradient == null ? bubbleColor : null,
        gradient: bubbleGradient,
        borderRadius: radius,
        border: (me && !failed) ? null : Border.all(color: borderColor),
        boxShadow: bubbleShadow,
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

    // A message still queued locally reads as visibly "sending" — faded,
    // the way WhatsApp/Telegram dim an outgoing bubble until it's acked.
    if (pending) {
      bubbleRow = Opacity(opacity: 0.6, child: bubbleRow);
    }

    // Forced LTR, independent of the app's locale/RTL setting: sent
    // bubbles always sit on the physical right and received on the left,
    // matching every mainstream messenger (WhatsApp/Telegram keep this
    // fixed even in Arabic). Only the text *inside* each bubble follows
    // its own script direction, via `_bodyDirection` above.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: GestureDetector(
        onLongPress: widget.selectMode ? null : () => _showActions(context),
        onTap: widget.selectMode
            ? () => widget.onToggleSelect?.call()
            : ((failed && widget.onRetry != null) ? widget.onRetry : null),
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
                    start: widget.isGroupChat
                        ? _avatarGutter + DbSpace.x2
                        : DbSpace.x1,
                    bottom: DbSpace.x1,
                  ),
                  child: Text(
                    message.senderUsername,
                    style:
                        DbType.label.copyWith(color: c.primary, fontSize: 11),
                  ),
                ),
              widget.selectMode
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 4),
                      decoration: BoxDecoration(
                        color: widget.selected
                            ? c.primary.withValues(alpha: 0.10)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: me
                            ? MainAxisAlignment.end
                            : MainAxisAlignment.start,
                        children: me
                            ? [
                                Flexible(child: bubbleRow),
                                const SizedBox(width: 8),
                                _SelectCircle(
                                  selected: widget.selected,
                                  palette: c,
                                ),
                              ]
                            : [
                                _SelectCircle(
                                  selected: widget.selected,
                                  palette: c,
                                ),
                                const SizedBox(width: 8),
                                Flexible(child: bubbleRow),
                              ],
                      ),
                    )
                  : bubbleRow,
              if (message.reactions.isNotEmpty)
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    top: DbSpace.x1,
                    start: !me && widget.isGroupChat
                        ? _avatarGutter + DbSpace.x2
                        : 0,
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
                style: DbType.bodyLg
                    .copyWith(color: fg, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Full-screen video playback for a video attachment. The controller is
//  created lazily on open (never while the bubble is just sitting in the
//  list) and torn down on close, so a long thread with several video
//  messages never holds more than one decoder alive at a time.
// ═══════════════════════════════════════════════════════════════════
class _VideoPlayerDialog extends StatefulWidget {
  const _VideoPlayerDialog({required this.url});
  final String url;

  @override
  State<_VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<_VideoPlayerDialog> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = controller;
    controller.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      controller.play();
    }).catchError((_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (_failed)
              const Icon(LucideIcons.videoOff, color: Colors.white54, size: 40)
            else if (!_ready || controller == null)
              const CircularProgressIndicator(color: Colors.white)
            else
              GestureDetector(
                onTap: () => setState(() {
                  controller.value.isPlaying
                      ? controller.pause()
                      : controller.play();
                }),
                child: AspectRatio(
                  aspectRatio: controller.value.aspectRatio,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      VideoPlayer(controller),
                      VideoProgressIndicator(controller, allowScrubbing: true),
                    ],
                  ),
                ),
              ),
            PositionedDirectional(
              top: 4,
              end: 4,
              child: IconButton(
                icon: const Icon(LucideIcons.x, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectCircle extends StatelessWidget {
  const _SelectCircle({required this.selected, required this.palette});
  final bool selected;
  final DbColors palette;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? c.primary : Colors.transparent,
        border: Border.all(
          color: selected ? c.primary : c.borderStrong,
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: selected
          ? const Icon(Icons.check, size: 12, color: Colors.white)
          : null,
    );
  }
}
