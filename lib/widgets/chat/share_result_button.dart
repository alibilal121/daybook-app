import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../providers/chat_provider.dart';
import '../db/db.dart';
import 'chat_picker_sheet.dart';

/// Drop onto any result screen.
///
/// Usage:
///   ShareResultButton(
///     payload: {
///       'kind': 'quiz',
///       'title': 'Chinese Basics Quiz',
///       'score': 85,
///       'total': 100,
///       'lessonId': 'lesson-1-1',
///       'url': '/app/results/quiz/42',
///     },
///   )
class ShareResultButton extends StatelessWidget {
  const ShareResultButton({
    super.key,
    required this.payload,
    this.label,
    this.icon = LucideIcons.share,
  });

  final Map<String, dynamic> payload;
  final String? label;
  final IconData icon;

  Future<void> _share(BuildContext context) async {
    final target = await showChatPicker(context);
    if (target == null || !context.mounted) return;

    final chat = context.read<ChatProvider>();
    final body = (payload['message'] ?? context.t('auto.check_out_my_result')).toString();

    await chat.sendMessage(
      target.id,
      body,
      attachmentType: 'result',
      metadata: {
        'kind': payload['kind'] ?? 'result',
        'title': payload['title'] ?? context.t('auto.result'),
        'score': payload['score'],
        'total': payload['total'],
        'unitId': payload['unitId'],
        'lessonId': payload['lessonId'],
        'url': payload['url'],
        'icon': payload['icon'],
      },
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('auto.shared'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: DbRadius.rPill),
        padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5, vertical: DbSpace.x3),
        textStyle: DbType.button,
      ),
      icon: Icon(icon, size: 18),
      label: Text(label ?? context.t('common.share')),
      onPressed: () => _share(context),
    );
  }
}