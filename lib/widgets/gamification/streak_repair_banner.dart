import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';

const int kRepairCost = 100;

class StreakRepairBanner extends StatefulWidget {
  const StreakRepairBanner({super.key});

  @override
  State<StreakRepairBanner> createState() => _StreakRepairBannerState();
}

class _StreakRepairBannerState extends State<StreakRepairBanner> {
  Map<String, dynamic>? _state;
  bool _repairing = false;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/gamification/summary');
      if (!mounted) return;
      setState(() {
        _state = r.data is Map ? Map<String, dynamic>.from(r.data) : null;
      });
    } catch (_) {}
  }

  Future<void> _repair() async {
    setState(() => _repairing = true);
    try {
      final api = context.read<ApiClient>();
      final r = await api.post('/gamification/streak/repair', data: {});
      final restored = (r.data as Map?)?['restoredStreak'];
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('ui.streak_restored_to_days', {'v0': (restored).toString()}))),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.t('ui.failed'))));
      }
    } finally {
      if (mounted) setState(() => _repairing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed || _state == null) return const SizedBox.shrink();
    final streak = (_state!['streak'] as num?)?.toInt() ?? 0;
    final longest = (_state!['longestStreak'] as num?)?.toInt() ?? 0;
    final gems = (_state!['gems'] as num?)?.toInt() ?? 0;
    if (streak > 0 || longest < 2) return const SizedBox.shrink();
    if (gems < kRepairCost) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE4E6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFECACA), width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.alertTriangle,
              color: Color(0xFFE11D48), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('ui.lost_your_day_streak', {'v0': (longest).toString()}),
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF9F1239))),
                const SizedBox(height: 2),
                Text(context.t('ui.repair_it_for_gems_and_keep_your_progress', {'v0': (kRepairCost).toString()}),
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFBE123C))),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: _repairing ? null : _repair,
                      icon: const EryduArt('gem', size: 22, fallback: '💎'),
                      label: Text(_repairing
                          ? context.t('ui.repairing')
                          : context.t('ui.repair_for', {'v0': (kRepairCost).toString()})),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        minimumSize: const Size(0, 34),
                        textStyle: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _dismissed = true),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFBE123C),
                        minimumSize: const Size(0, 34),
                        textStyle: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      child: Text(context.t('auto.dismiss')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
