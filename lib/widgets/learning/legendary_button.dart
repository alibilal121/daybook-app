import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/extra_api.dart';
import '../../core/i18n/l10n.dart';

class LegendaryButton extends StatefulWidget {
  const LegendaryButton({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<LegendaryButton> createState() => _LegendaryButtonState();
}

class _LegendaryButtonState extends State<LegendaryButton> {
  bool _busy = false;

  Future<void> _open() async {
    setState(() => _busy = true);
    try {
      final data =
          await context.read<ExtraApi>().legendaryStart(widget.lessonId);
      if (!mounted) return;
      if (data == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(context.t('auto.legendary_mode_not_available_yet'))),
        );
        return;
      }
      // Navigate to lesson in legendary mode
      Navigator.pushNamed(
        context,
        '/exercise',
        arguments: {
          'lessonId': widget.lessonId,
          'lessonTitle': data['title'] ?? context.t('auto.legendary_lesson'),
          'unitTitle': data['unit_title'],
          'legendary': true,
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const EryduArt('sparkle', size: 24, fallback: '✨'),
      label: Text(_busy
          ? context.t('common.loading')
          : context.t('auto.legendary_mode')),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.purple.shade700,
        side: BorderSide(color: Colors.purple.shade200),
      ),
      onPressed: _busy ? null : _open,
    );
  }
}
