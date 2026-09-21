import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../providers/chat_provider.dart';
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
    this.label = 'Share',
    this.icon = LucideIcons.share,
  });

  final Map<String, dynamic> payload;
  final String label;
  final IconData icon;

  Future<void> _share(BuildContext context) async {
    final target = await showChatPicker(context);
    if (target == null) return;

    final chat = context.read<ChatProvider>();
    final body = (payload['message'] ?? 'Check out my result!').toString();

    await chat.sendMessage(
      target.id,
      body,
      attachmentType: 'result',
      metadata: {
        'kind': payload['kind'] ?? 'result',
        'title': payload['title'] ?? 'Result',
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
        const SnackBar(content: Text('Shared')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      icon: Icon(icon, size: 18),
      label: Text(label),
      onPressed: () => _share(context),
    );
  }
}
