import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/db.dart';

/// One row in a [showChatActionSheet] menu.
class ChatAction {
  const ChatAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;
}

/// The one menu chrome every chat surface should use for a short set of
/// actions on something — a message, a chat-list row, a group member.
/// Floating rounded card over a dimmed barrier, not a full-width sheet:
/// this is for a handful of choices anchored to whatever was pressed, the
/// same shape WhatsApp/Telegram use for message and row long-presses.
///
/// For a long, settings-style menu (the thread's "⋮" conversation menu,
/// which can run to ~11 rows) use a real [showModalBottomSheet] with
/// `showDragHandle: true` instead — this one doesn't scroll.
Future<void> showChatActionSheet(
  BuildContext context, {
  String? title,
  required List<ChatAction> actions,
}) {
  HapticFeedback.selectionClick();
  final c = DbColors.of(context);
  final destructiveStartIndex = actions.indexWhere((a) => a.destructive);

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      DbSpace.x5, DbSpace.x4, DbSpace.x5, DbSpace.x2),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      title,
                      style: DbType.titleLg.copyWith(color: c.text),
                    ),
                  ),
                ),
              for (var i = 0; i < actions.length; i++) ...[
                // One hairline before the destructive block starts —
                // mirrors the well-known apps' "actions, then Delete/Leave
                // in red" grouping instead of mixing them into one list.
                if (i == destructiveStartIndex && i > 0)
                  Divider(height: 1, thickness: 1, color: c.border),
                _ChatActionRow(action: actions[i], palette: c, ctx: ctx),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _ChatActionRow extends StatelessWidget {
  const _ChatActionRow({
    required this.action,
    required this.palette,
    required this.ctx,
  });

  final ChatAction action;
  final DbColors palette;
  final BuildContext ctx;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    final fg = action.destructive ? c.danger : c.text;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.pop(ctx);
          action.onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x5,
            vertical: DbSpace.x3 + 2,
          ),
          child: Row(
            children: [
              Icon(
                action.icon,
                size: 20,
                color: action.destructive ? c.danger : c.textMuted,
              ),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                child: Text(
                  action.label,
                  style: DbType.bodyLg
                      .copyWith(color: fg, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
