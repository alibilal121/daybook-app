import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/extra_api.dart';
import '../../providers/gamification_provider.dart';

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
        SnackBar(content: Text(ok ? 'Streak repaired' : 'Could not repair')),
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
        SnackBar(content: Text(ok ? 'Streak frozen' : 'Could not freeze')),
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
                Icon(LucideIcons.snowflake, color: Colors.blue.shade400),
                const SizedBox(width: 8),
                const Text('Streak protection',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Use a freeze to save your streak for one day, or repair a broken streak with XP.',
              style: TextStyle(fontSize: 12, color: theme.disabledColor),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(LucideIcons.snowflake, size: 16),
                    label: const Text('Freeze'),
                    onPressed: _busy ? null : _freeze,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(LucideIcons.wrench, size: 16),
                    label: const Text('Repair'),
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
