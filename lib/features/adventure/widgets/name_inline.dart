import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';

/// Compact inline name editor. Tap → text field. Enter saves, Esc cancels,
/// blur saves. Same behaviour as React's NameInline.jsx.
class NameInline extends StatefulWidget {
  const NameInline({
    super.key,
    required this.value,
    required this.onCommit,
    this.placeholder = 'Add your name',
    this.loading = false,
  });

  final String? value;
  final Future<void> Function(String) onCommit;
  final String placeholder;
  final bool loading;

  @override
  State<NameInline> createState() => _NameInlineState();
}

class _NameInlineState extends State<NameInline> {
  bool _editing = false;
  late TextEditingController _ctrl;
  late FocusNode _focus;

  static const _gold = Color(0xFFF5DCA0);
  static const _goldDim = Color(0xB8E8C87A);
  static const _goldFaint = Color(0x66F0E4C8);
  static const _serif = 'Rubik'; // closest available serif; swap if a serif face ships

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value ?? '');
    _focus = FocusNode();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) _commit();
    });
  }

  @override
  void didUpdateWidget(covariant NameInline old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !_editing) {
      _ctrl.text = widget.value ?? '';
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startEditing() {
    if (widget.loading) return;
    setState(() {
      _editing = true;
      _ctrl.text = widget.value ?? '';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  Future<void> _commit() async {
    final trimmed = _ctrl.text.trim();
    setState(() => _editing = false);
    if (trimmed.isEmpty || trimmed == widget.value) {
      _ctrl.text = widget.value ?? '';
      return;
    }
    try {
      await widget.onCommit(trimmed);
    } catch (_) {
      // The save failed — revert the displayed text rather than leaving
      // an unsaved value on screen. Callers surface their own error UI
      // (e.g. a SnackBar) from within onCommit.
      if (mounted) setState(() => _ctrl.text = widget.value ?? '');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      return SizedBox(
        width: 220,
        child: TextField(
          controller: _ctrl,
          focusNode: _focus,
          enabled: !widget.loading,
          maxLength: 32,
          textInputAction: TextInputAction.done,
          style: const TextStyle(
            fontFamily: _serif,
            fontSize: 22,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: _gold,
          ),
          cursorColor: _goldDim,
          decoration: InputDecoration(
            counterText: '',
            isDense: true,
            contentPadding: const EdgeInsets.fromLTRB(2, 4, 2, 8),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: _goldDim, width: 1),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: _gold, width: 1.4),
            ),
          ),
          onSubmitted: (_) => _commit(),
          onTapOutside: (_) => _commit(),
        ),
      );
    }

    final hasValue = (widget.value ?? '').isNotEmpty;
    return GestureDetector(
      onTap: _startEditing,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                hasValue ? widget.value! : widget.placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: _serif,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: hasValue ? _gold : _goldFaint,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Icon(LucideIcons.pencil, size: 16, color: _goldDim),
          ],
        ),
      ),
    );
  }
}
