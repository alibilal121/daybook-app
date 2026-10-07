import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import '../../providers/prefs_provider.dart';
import '../../screens/onboarding/setup_text.dart';
import '../db/db.dart';

/// Weekly new-word goal: progress bar for this week and, when [editable],
/// the goal sizes. Mirrors daybook-web components/WeeklyGoal.jsx.
class WeeklyGoalCard extends StatefulWidget {
  const WeeklyGoalCard({super.key, this.editable = false});
  final bool editable;

  @override
  State<WeeklyGoalCard> createState() => _WeeklyGoalCardState();
}

class _WeeklyGoalCardState extends State<WeeklyGoalCard> {
  static const _goals = [25, 50, 100, 200, 300];
  int _done = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    try {
      final r = await context.read<ApiClient>().get('/onboarding/status');
      final n = r.data is Map ? (r.data['wordsThisWeek'] as num?)?.toInt() ?? 0 : 0;
      if (mounted) setState(() => _done = n);
    } catch (_) {}
  }

  String _q(String id, [Map<String, Object> vars = const {}]) {
    final key = 'setup.$id';
    final strings = context.strings;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    var out = strings.has(key) ? strings.t(key) : (kSetupText[id]?[ar ? 1 : 0] ?? id);
    vars.forEach((k, v) => out = out.replaceAll('{$k}', '$v'));
    return out;
  }

  Future<void> _pick(int n) async {
    final prefs = context.read<PrefsProvider>();
    if (_saving || prefs.prefs.weeklyWordGoal == n) return;
    setState(() => _saving = true);
    final ok = await prefs.setWeeklyGoal(n);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_q('failed'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final goal = context.watch<PrefsProvider>().prefs.weeklyWordGoal ?? 0;
    if (goal == 0 && !widget.editable) return const SizedBox.shrink();
    final pct = goal == 0 ? 0.0 : (_done / goal).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_q('weeklyGoalLabel'),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.text)),
          if (goal > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(value: pct, minHeight: 8, backgroundColor: c.border, color: c.primary),
            ),
            const SizedBox(height: 6),
            Text(_q('weeklyProgress', {'done': _done, 'goal': goal}),
                style: TextStyle(fontSize: 12, color: c.textMuted)),
          ],
          if (widget.editable) ...[
            const SizedBox(height: 12),
            Row(children: [
              for (final n in _goals)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => _pick(n),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: goal == n ? c.primary : c.border, width: 2),
                        backgroundColor: goal == n ? c.primarySubtle : null,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      child: Text('$n', style: TextStyle(fontWeight: FontWeight.w700, color: goal == n ? c.primary : c.text)),
                    ),
                  ),
                ),
            ]),
          ],
        ],
      ),
    );
  }
}
