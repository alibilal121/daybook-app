import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/i18n/l10n.dart';
import '../../widgets/db/db.dart';
import 'clip_models.dart';
import 'hear_it_panel.dart';

/// "Hear it" chip for a word: opens a bottom sheet with real clips of
/// people saying it. Mirrors React components/clips/HearItButton.jsx.
class HearItButton extends StatelessWidget {
  const HearItButton({super.key, required this.word, this.lang, this.iconOnly = false});
  final String word;
  final String? lang;
  final bool iconOnly;

  static Future<void> open(BuildContext context, String word, String? lang) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: DbColors.of(context).bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(DbSpace.x4, DbSpace.x2, DbSpace.x4, DbSpace.x6),
          children: [
            Row(children: [
              const Icon(LucideIcons.ear, size: 20),
              const SizedBox(width: DbSpace.x2),
              Expanded(child: Text(word, style: DbType.titleLg)),
              IconButton(icon: const Icon(LucideIcons.x), onPressed: () => Navigator.pop(ctx)),
            ]),
            const SizedBox(height: DbSpace.x2),
            HearItPanel(query: word, lang: toLangCode(lang)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final label = context.t('hearIt.title') == 'hearIt.title' ? 'Hear it' : context.t('hearIt.title');
    if (iconOnly) {
      return IconButton(
        tooltip: '$label: $word',
        icon: Icon(LucideIcons.ear, color: c.info, size: 18),
        onPressed: () => open(context, word, lang),
      );
    }
    return ActionChip(
      avatar: Icon(LucideIcons.ear, size: 14, color: c.info),
      label: Text('$label · $word', style: TextStyle(color: c.info, fontWeight: FontWeight.w700, fontSize: 12)),
      backgroundColor: c.info.withValues(alpha: 0.08),
      side: BorderSide(color: c.info.withValues(alpha: 0.3), width: 2),
      onPressed: () => open(context, word, lang),
    );
  }
}
