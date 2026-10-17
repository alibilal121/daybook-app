import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/extra_api.dart';
import '../../providers/gamification_provider.dart';
import '../../core/i18n/l10n.dart';

class StreakRepairCard extends StatefulWidget {
  const StreakRepairCard({super.key});
  @override
  State<StreakRepairCard> createState() => _StreakRepairCardState();
}

class _StreakRepairCardState extends State<StreakRepairCard> {
  bool _busy = false;

  Future<void> _repair() async {
    setState(() => _busy = true);
    try {
      final ok = await context.read<ExtraApi>().repairStreak();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(ok
                ? context.t('auto.streak_repaired')
                : context.t('auto.could_not_repair'))),
      );
      if (ok) {
        context.read<GamificationProvider>().loadSummary(force: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _freeze() async {
    setState(() => _busy = true);
    try {
      final ok = await context.read<ExtraApi>().freezeStreak();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(ok
                ? context.t('auto.streak_frozen')
                : context.t('auto.could_not_freeze'))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const EryduArt('freeze', size: 33, fallback: '❄️'),
                const SizedBox(width: 8),
                Text(context.t('auto.streak_protection'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              context.t(
                  'auto.use_a_freeze_to_save_your_streak_for_one_day_or_repair_a_bro'),
              style: TextStyle(fontSize: 12, color: theme.disabledColor),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(LucideIcons.snowflake, size: 16),
                    label: Text(context.t('auto.freeze')),
                    onPressed: _busy ? null : _freeze,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(LucideIcons.wrench, size: 16),
                    label: Text(context.t('auto.repair')),
                    onPressed: _busy ? null : _repair,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
