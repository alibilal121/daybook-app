import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/audio/voice_service.dart';
import '../../core/i18n/l10n.dart';
import '../../models/chat.dart';
import '../db/db.dart';
import 'emoji_picker.dart';

// ═══════════════════════════════════════════════════════════════════
//  ChatComposer
//
//    [+]  ( ▍Replying to Sara                  ✕ )  ( ● )
//         (  Message…                          ☺ )
//
//  One bar, four states — idle, typing, recording, uploading — and one
//  control that always says what a tap will do: the primary circle is
//  the mic, then send, then an upload ring, then "send voice message".
//  Everything around it stays quiet: muted icons and a borderless
//  capsule that only draws a ring while it has focus.
//
//  The caller owns the TextEditingController (it restores and persists
//  drafts) and performs the actual sends and uploads. Purely visual
//  state — focus, text direction, the recording session — lives here,
//  so a keystroke rebuilds this bar instead of the whole thread.
// ═══════════════════════════════════════════════════════════════════

/// Height of every control in the bar and of one line of input, so at
/// rest the capsule and both buttons sit on one line. 44 is the smallest
/// comfortable touch target.
const double _kControl = 44;
const double _kRadius = _kControl / 2;

/// Gap between the capsule's edge and the reply quote nested inside it.
/// The quote's corner radius is derived from it so the curves stay
/// concentric.
const double _kQuoteInset = 5;

const double _kFontSize = 15;
const double _kLineHeight = 1.4;

/// Vertical padding that makes one line of text exactly fill the capsule
/// (inside its 1px ring).
const double _kFieldPadV = (_kControl - 2 - _kFontSize * _kLineHeight) / 2;

const Duration _kMotion = Duration(milliseconds: 180);

class ChatComposer extends StatefulWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.onSend,
    required this.onAttach,
    required this.onVoiceRecorded,
    this.onChanged,
    this.replyingTo,
    this.onCancelReply,
    this.busy = false,
    this.progress = 0,
  });

  /// Owned by the caller, which restores and persists drafts through it.
  final TextEditingController controller;

  /// Send the current text. Only called when there is text to send.
  final VoidCallback onSend;

  /// Open the attachment picker.
  final VoidCallback onAttach;

  /// A voice message of at least one second finished recording at `path`.
  final ValueChanged<String> onVoiceRecorded;

  /// User edits (typing, emoji) — not programmatic changes such as the
  /// clear after a send.
  final ValueChanged<String>? onChanged;

  /// Message being replied to, shown as a quote inside the capsule.
  final ChatMessage? replyingTo;
  final VoidCallback? onCancelReply;

  /// An upload is in flight: sending pauses and [progress] (0–1) fills a
  /// ring on the send button.
  final bool busy;
  final double progress;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  late final FocusNode _focusNode =
  FocusNode(debugLabel: 'ChatComposer', onKeyEvent: _onKeyEvent);

  bool _hasText = false;
  bool _focused = false;
  TextDirection? _typedDirection;

  bool _recording = false;
  int _recordSeconds = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_syncText);
    _focusNode.addListener(_syncFocus);
    _readText();
  }

  @override
  void didUpdateWidget(ChatComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncText);
      widget.controller.addListener(_syncText);
      _readText();
    }
    // Choosing "Reply" lands the caret in the field, ready to type.
    final reply = widget.replyingTo;
    if (reply != null && reply.id != oldWidget.replyingTo?.id && !_recording) {
      _focusNode.requestFocus();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncText);
    _focusNode.dispose();
    // Leaving mid-recording (thread closed, select mode) discards the take
    // instead of letting the recorder run on with no UI attached.
    if (_recording) unawaited(_discardRecording());
    super.dispose();
  }

  // ── Text & focus ─────────────────────────────────────────────────

  void _readText() {
    final text = widget.controller.text;
    _hasText = text.trim().isNotEmpty;
    _typedDirection = _directionOf(text);
  }

  /// Runs for every change — typing, emoji, the draft restore, the clear
  /// after a send — so the send/mic state can't go stale, but only
  /// rebuilds when something visible changed (not on caret moves).
  void _syncText() {
    final text = widget.controller.text;
    final hasText = text.trim().isNotEmpty;
    final direction = _directionOf(text);
    if (hasText == _hasText && direction == _typedDirection) return;
    setState(() {
      _hasText = hasText;
      _typedDirection = direction;
    });
  }

  void _syncFocus() {
    if (_focused == _focusNode.hasFocus) return;
    setState(() => _focused = _focusNode.hasFocus);
  }

  // ── Keyboard ─────────────────────────────────────────────────────

  /// Desktop keyboards: Enter sends, Shift+Enter adds a line. On phones
  /// Return always inserts a newline — the send button is right there,
  /// and that's what people expect from a multi-line chat field.
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (!_enterSends || event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.enter &&
        key != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    // Never steal the Enter that commits an in-progress IME composition.
    if (HardwareKeyboard.instance.isShiftPressed ||
        widget.controller.value.composing.isValid) {
      return KeyEventResult.ignored;
    }
    _send();
    return KeyEventResult.handled;
  }

  static bool get _enterSends => switch (defaultTargetPlatform) {
    TargetPlatform.macOS ||
    TargetPlatform.windows ||
    TargetPlatform.linux =>
    true,
    _ => false,
  };

  // ── Actions ──────────────────────────────────────────────────────

  void _send() {
    if (widget.busy || !_hasText) return;
    HapticFeedback.selectionClick();
    widget.onSend();
  }

  Future<void> _openEmojiPicker() {
    final c = DbColors.of(context);
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => EmojiPickerSheet(onPick: _insertAtCaret),
    );
  }

  /// Inserts at the caret (replacing any selection) instead of always
  /// appending, and reports the edit so drafts and "typing…" keep up.
  void _insertAtCaret(String insert) {
    final value = widget.controller.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : value.text.length;
    final text = value.text.replaceRange(start, end, insert);
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + insert.length),
    );
    widget.onChanged?.call(text);
  }

  // ── Voice ────────────────────────────────────────────────────────

  Future<void> _startRecording() async {
    _focusNode.unfocus();
    _recordSeconds = 0;
    final result = await VoiceService.start(onTick: (seconds) {
      if (mounted) setState(() => _recordSeconds = seconds);
    });
    if (!mounted) {
      if (result == VoiceStartResult.ok) unawaited(_discardRecording());
      return;
    }
    switch (result) {
      case VoiceStartResult.ok:
        HapticFeedback.mediumImpact();
        setState(() => _recording = true);
      case VoiceStartResult.permissionDenied:
        _snack(context.t('speaking.permissionDenied'));
      case VoiceStartResult.error:
        _snack(_tr(context, 'chat.composer.recordError',
            'Could not start recording. Please try again.'));
    }
  }

  Future<void> _finishRecording() async {
    if (!_recording) return;
    final seconds = _recordSeconds;
    // Flip the UI first so a double tap can't stop the recorder twice.
    setState(() => _recording = false);
    final path = await VoiceService.stop();
    if (path == null || !mounted) return;
    if (seconds < 1) {
      _snack(context.t('chat.recordingTooShort'));
      return;
    }
    HapticFeedback.selectionClick();
    widget.onVoiceRecorded(path);
  }

  Future<void> _cancelRecording() async {
    if (!_recording) return;
    HapticFeedback.lightImpact();
    setState(() => _recording = false);
    await _discardRecording();
  }

  Future<void> _discardRecording() async {
    try {
      await VoiceService.cancel();
    } catch (_) {
      // The take is being thrown away either way.
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  // ── Build ────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final motion =
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : _kMotion;

    final _SendMode mode;
    final VoidCallback? onPrimary;
    final String primaryLabel;
    if (_recording) {
      mode = _SendMode.send;
      onPrimary = _finishRecording;
      primaryLabel =
          _tr(context, 'chat.composer.sendVoice', 'Send voice message');
    } else if (widget.busy) {
      mode = _SendMode.busy;
      onPrimary = null;
      primaryLabel = _tr(context, 'chat.composer.uploading', 'Uploading…');
    } else if (_hasText) {
      mode = _SendMode.send;
      onPrimary = _send;
      primaryLabel = _tr(context, 'chat.composer.send', 'Send');
    } else {
      mode = _SendMode.mic;
      onPrimary = _startRecording;
      primaryLabel =
          _tr(context, 'chat.composer.record', 'Record voice message');
    }

    return DecoratedBox(
      // Full-bleed: the surface paints to the true bottom edge; SafeArea
      // insets only the content.
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        // Where the device already reserves space below (home indicator,
        // gesture bar) that inset is the bottom margin; elsewhere 8.
        minimum: const EdgeInsets.only(bottom: DbSpace.x2),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
              DbSpace.x1, DbSpace.x2, DbSpace.x2, 0),
          child: Row(
            // Controls stay on the last line as the field grows.
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedSwitcher(
                duration: motion,
                transitionBuilder: _pop,
                child: _recording
                    ? _BarIcon(
                  key: const ValueKey('discard'),
                  icon: LucideIcons.trash2,
                  color: c.danger,
                  tooltip: _tr(context, 'chat.composer.discardVoice',
                      'Discard recording'),
                  onPressed: _cancelRecording,
                )
                    : _BarIcon(
                  key: const ValueKey('attach'),
                  icon: LucideIcons.plus,
                  color: c.textMuted,
                  tooltip:
                  _tr(context, 'chat.composer.attach', 'Attach'),
                  onPressed: widget.busy ? null : widget.onAttach,
                ),
              ),
              const SizedBox(width: DbSpace.x1),
              Expanded(child: _buildCapsule(c, motion)),
              const SizedBox(width: DbSpace.x2),
              _SendButton(
                mode: mode,
                progress: widget.progress,
                label: primaryLabel,
                motion: motion,
                onPressed: onPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCapsule(DbColors c, Duration motion) {
    final reply = widget.replyingTo;
    return AnimatedContainer(
      duration: motion,
      curve: Curves.easeOut,
      constraints: const BoxConstraints(minHeight: _kControl),
      decoration: BoxDecoration(
        // Recording tints the capsule so the mode reads at a glance.
        color: _recording
            ? Color.alphaBlend(c.danger.withValues(alpha: 0.08), c.surfaceAlt)
            : c.surfaceAlt,
        borderRadius: BorderRadius.circular(_kRadius),
        // Always 1px; only the colour animates, so gaining focus never
        // shifts the layout.
        border: Border.all(
          color: c.primary.withValues(alpha: _focused ? 0.45 : 0),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSwitcher(
            duration: motion,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: _reveal,
            child: reply == null
                ? const SizedBox.shrink()
                : Padding(
              key: ValueKey(reply.id),
              padding: const EdgeInsetsDirectional.fromSTEB(
                  _kQuoteInset, _kQuoteInset, _kQuoteInset, 0),
              child: _ReplyQuote(
                message: reply,
                onClose: widget.onCancelReply,
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: motion,
            transitionBuilder: _fade,
            child: _recording
                ? _RecordingStrip(
              key: const ValueKey('recording'),
              seconds: _recordSeconds,
            )
                : _buildInput(c),
          ),
        ],
      ),
    );
  }

  Widget _buildInput(DbColors c) {
    final style = DbType.body.copyWith(
      color: c.text,
      fontSize: _kFontSize,
      height: _kLineHeight,
    );
    return Row(
      key: const ValueKey('input'),
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: widget.controller,
            focusNode: _focusNode,
            onChanged: widget.onChanged,
            minLines: 1,
            maxLines: 6,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            textCapitalization: TextCapitalization.sentences,
            // Follows what's typed, so Arabic in an English UI (or the
            // reverse) aligns and flows the right way.
            textDirection: _typedDirection,
            style: style,
            cursorColor: c.primary,
            cursorWidth: 2,
            cursorRadius: const Radius.circular(2),
            // The Scaffold already manages keyboard insets for the composer.
            // Avoid an extra TextField auto-scroll offset fighting that layout.
            scrollPadding: EdgeInsets.zero,
            decoration: InputDecoration(
              hintText: context.t('auto.message_2'),
              hintStyle: style.copyWith(color: c.textFaint),
              hintMaxLines: 1,
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: const EdgeInsetsDirectional.fromSTEB(
                  DbSpace.x4, _kFieldPadV, DbSpace.x1, _kFieldPadV),
            ),
          ),
        ),
        _BarIcon(
          icon: LucideIcons.smile,
          color: c.textMuted,
          tooltip: _tr(context, 'chat.composer.emoji', 'Emoji'),
          width: 40,
          height: _kControl - 2,
          onPressed: _openEmojiPicker,
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Send / mic — the one accent in the bar. The glyph always names what
//  a tap will do; while an upload runs, the button is the progress.
// ═══════════════════════════════════════════════════════════════════
enum _SendMode { mic, send, busy }

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.mode,
    required this.progress,
    required this.label,
    required this.motion,
    required this.onPressed,
  });

  final _SendMode mode;
  final double progress;
  final String label;
  final Duration motion;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final determinate = progress > 0 && progress < 1;
    final Widget glyph = switch (mode) {
      _SendMode.mic => const Icon(LucideIcons.mic, size: 20),
    // A paper plane points "forward" — mirror it in right-to-left UIs.
      _SendMode.send => Transform.flip(
        flipX: Directionality.of(context) == TextDirection.rtl,
        child: const Icon(LucideIcons.send, size: 19),
      ),
    // Indeterminate before the first byte and while the server finishes
    // up after the last one.
      _SendMode.busy => SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(
          value: determinate ? progress : null,
          strokeWidth: 2.2,
          strokeCap: StrokeCap.round,
          color: Colors.white,
          backgroundColor: Colors.white.withValues(alpha: 0.25),
          semanticsValue:
          determinate ? '${(progress * 100).round()}%' : null,
        ),
      ),
    };

    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        container: true,
        button: true,
        enabled: onPressed != null,
        label: label,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: DbShadow.soft,
          ),
          child: Material(
            color: c.primary,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: SizedBox.square(
                dimension: _kControl,
                child: IconTheme.merge(
                  data: const IconThemeData(color: Colors.white),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: motion,
                      transitionBuilder: _pop,
                      child: KeyedSubtree(key: ValueKey(mode), child: glyph),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Quiet icon button with an exact footprint.
// ═══════════════════════════════════════════════════════════════════
class _BarIcon extends StatelessWidget {
  const _BarIcon({
    super.key,
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onPressed,
    this.width = _kControl,
    this.height = _kControl,
    this.iconSize = 22,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback? onPressed;
  final double width;
  final double height;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: iconSize),
      // Colour goes through the button (not the Icon) so the disabled
      // state actually dims.
      color: color,
      disabledColor: color.withValues(alpha: 0.38),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.standard,
      constraints: BoxConstraints.tightFor(width: width, height: height),
      // Exactly the size above: no invisible 48dp tap padding making the
      // bar taller than it looks.
      style: const ButtonStyle(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Reply quote — nested inside the capsule, accent bar on the leading
//  edge (flips sides in RTL).
// ═══════════════════════════════════════════════════════════════════
class _ReplyQuote extends StatelessWidget {
  const _ReplyQuote({required this.message, required this.onClose});

  final ChatMessage message;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final kind = _attachmentKind(context, message.attachmentType);
    final body = message.body.trim().replaceAll(RegExp(r'\s+'), ' ');
    final preview = body.isNotEmpty ? body : (kind?.label ?? '');
    final lineStyle = DbType.caption.copyWith(fontSize: 13);

    return ClipRRect(
      borderRadius: BorderRadius.circular(_kRadius - _kQuoteInset - 1),
      child: ColoredBox(
        color: c.primarySubtle,
        child: Stack(
          children: [
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: 3,
              child: ColoredBox(color: c.primary),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(
                  start: DbSpace.x3 + 1, top: DbSpace.x2, bottom: DbSpace.x2),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${context.t('chat.replyingTo')} ${message.senderUsername}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: lineStyle.copyWith(
                            color: c.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            if (kind != null) ...[
                              Icon(kind.icon, size: 14, color: c.textMuted),
                              const SizedBox(width: DbSpace.x1),
                            ],
                            Expanded(
                              child: Text(
                                preview,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: lineStyle.copyWith(color: c.textMuted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _BarIcon(
                    icon: LucideIcons.x,
                    color: c.textMuted,
                    tooltip: _tr(
                        context, 'chat.composer.cancelReply', 'Cancel reply'),
                    width: 36,
                    height: 36,
                    iconSize: 17,
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Recording strip — replaces the input while a voice message records.
// ═══════════════════════════════════════════════════════════════════
class _RecordingStrip extends StatelessWidget {
  const _RecordingStrip({super.key, required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _kControl - 2),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
            start: DbSpace.x4, end: DbSpace.x3),
        child: Row(
          children: [
            _PulsingDot(color: c.danger),
            const SizedBox(width: DbSpace.x2 + 2),
            Text(
              _clock(seconds),
              style: DbType.body.copyWith(
                color: c.text,
                fontSize: _kFontSize,
                fontWeight: FontWeight.w600,
                // Fixed-width digits so the timer doesn't jitter.
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: DbSpace.x3),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  context.t('auto.recording'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.caption.copyWith(
                    color: c.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bar's only ambient motion: it marks a live microphone, and holds
/// still when the OS asks for reduced motion.
class _PulsingDot extends StatefulWidget {
  const _PulsingDot({required this.color});

  final Color color;

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _opacity = Tween<double>(begin: 0.3, end: 1)
      .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SizedBox.square(
        dimension: 8,
        child: DecoratedBox(
          decoration:
          BoxDecoration(color: widget.color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Helpers
// ═══════════════════════════════════════════════════════════════════

Widget _fade(Widget child, Animation<double> animation) =>
    FadeTransition(opacity: animation, child: child);

Widget _pop(Widget child, Animation<double> animation) => FadeTransition(
  opacity: animation,
  child: ScaleTransition(
    scale: Tween<double>(begin: 0.6, end: 1).animate(animation),
    child: child,
  ),
);

/// Grows up out of the input row as it appears, sinks back as it leaves.
Widget _reveal(Widget child, Animation<double> animation) => SizeTransition(
  sizeFactor: animation,
  alignment: Alignment.bottomLeft,
  child: FadeTransition(opacity: animation, child: child),
);

/// `context.t` with an English fallback, so the new keys read well before
/// they reach the locale files.
String _tr(BuildContext context, String key, String fallback) {
  final value = context.t(key);
  return value.isEmpty || value == key ? fallback : value;
}

typedef _Kind = ({IconData icon, String label});

_Kind? _attachmentKind(BuildContext context, String? type) => switch (type) {
  'image' => (icon: LucideIcons.image, label: context.t('auto.photo')),
  'video' => (icon: LucideIcons.video, label: context.t('auto.video')),
  'audio' => (
  icon: LucideIcons.mic,
  label: _tr(context, 'chat.composer.voiceMessage', 'Voice message'),
  ),
  'file' => (icon: LucideIcons.fileText, label: context.t('auto.document')),
  _ => null,
};

String _clock(int totalSeconds) {
  final minutes = totalSeconds ~/ 60;
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

/// The first strong character decides, as in the Unicode bidi algorithm.
/// Null (nothing typed yet, or only digits and emoji) → the ambient
/// direction.
TextDirection? _directionOf(String text) {
  for (final rune in text.runes) {
    if (_isRtl(rune)) return TextDirection.rtl;
    if (_isLtr(rune)) return TextDirection.ltr;
  }
  return null;
}

bool _isRtl(int c) {
  // Arabic-Indic digits are numbers, not letters: they don't set direction.
  if ((c >= 0x0660 && c <= 0x0669) || (c >= 0x06F0 && c <= 0x06F9)) {
    return false;
  }
  return (c >= 0x0590 && c <= 0x08FF) || // Hebrew, Arabic, Syriac, Thaana…
      (c >= 0xFB1D && c <= 0xFDFF) || // presentation forms A
      (c >= 0xFE70 && c <= 0xFEFC); // presentation forms B
}

bool _isLtr(int c) =>
    (c >= 0x41 && c <= 0x5A) || // A–Z
        (c >= 0x61 && c <= 0x7A) || // a–z
        (c >= 0xC0 && c <= 0x024F && c != 0xD7 && c != 0xF7) || // Latin ext.
        (c >= 0x0370 && c <= 0x058F) || // Greek, Cyrillic, Armenian
        (c >= 0x0900 && c <= 0x1FFF) || // Indic, SE Asian, Latin/Greek ext.
        (c >= 0x3040 && c <= 0x9FFF) || // kana, CJK
        (c >= 0xAC00 && c <= 0xD7AF); // Hangul