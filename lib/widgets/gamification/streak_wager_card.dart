import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';

class StreakWagerCard extends StatefulWidget {
  const StreakWagerCard({super.key});

  @override
  State<StreakWagerCard> createState() => _StreakWagerCardState();
}

class _StreakWagerCardState extends State<StreakWagerCard> {
  Map<String, dynamic>? _state;
  bool _loading = true;
  bool _placing = false;
  double _bet = 50;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/gamification/wager/today');
      if (!mounted) return;
      setState(() {
        _state = r.data is Map ? Map<String, dynamic>.from(r.data) : null;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _place() async {
    setState(() => _placing = true);
    try {
      final api = context.read<ApiClient>();
      await api.post('/gamification/wager/place',
          data: {'bet': _bet.toInt(), 'goalLessons': 1});
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _state == null) return const SizedBox.shrink();
    final t = context.watch<LocaleProvider>().strings;
    final p = AppPalette.of(context);

    final wager = _state!['wager'];
    final gems = (_state!['gems'] as num?)?.toInt() ?? 0;
    final dailyGoal = (_state!['dailyGoal'] as num?)?.toInt() ?? 1;
    final lessonsDone = (_state!['lessonsDone'] as num?)?.toInt() ?? 0;
    final minBet = (_state!['minBet'] as num?)?.toInt() ?? 10;
    final maxBet = (_state!['maxBet'] as num?)?.toInt() ?? 200;

    if (wager is Map) {
      final w = Map<String, dynamic>.from(wager);
      final status = w['status']?.toString() ?? '';
      final bet = (w['bet_gems'] as num?)?.toInt() ?? 0;
      final goal = (w['goal_lessons'] as num?)?.toInt() ?? 1;

      if (status == 'active') {
        final pct = (lessonsDone / goal).clamp(0.0, 1.0);
        return _Frame(
          border: const Color(0xFFFCD34D),
          bg: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.flame, color: AppColors.amber, size: 20),
                  const SizedBox(width: 8),
                  Text(t.t('game.streakWager'),
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: p.ink)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('$bet 💎',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF92400E))),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('$lessonsDone / $goal lessons',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.slate)),
                  const Spacer(),
                  Text('Win ${bet * 2} 💎',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.slate)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct, minHeight: 8,
                  backgroundColor: p.line, color: AppColors.amber,
                ),
              ),
              const SizedBox(height: 10),
              Text('Complete $goal lesson${goal > 1 ? "s" : ""} today to win your bet back doubled.',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.slate)),
            ],
          ),
        );
      }

      if (status == 'won') {
        return _Frame(
          border: const Color(0xFF6EE7B7), bg: const Color(0xFFECFDF5),
          child: Row(
            children: [
              const Icon(LucideIcons.checkCircle, color: Color(0xFF059669), size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Wager won!',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF065F46))),
                    SizedBox(height: 2),
                    Text('Come back tomorrow for a new one.',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF047857))),
                  ],
                ),
              ),
            ],
          ),
        );
      }

      if (status == 'lost') {
        return _Frame(
          border: const Color(0xFFFECACA), bg: const Color(0xFFFFE4E6),
          child: Row(
            children: [
              const Icon(LucideIcons.x, color: Color(0xFFE11D48), size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.t('game.wagerLost'),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF9F1239))),
                    const SizedBox(height: 2),
                    const Text('Try again tomorrow — smaller bet, bigger chance.',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFBE123C))),
                  ],
                ),
              ),
            ],
          ),
        );
      }
    }

    // No wager — show the bet sheet
    // Ensure min/max are valid even when gems < minBet
    final minB = minBet.toDouble();
    final capRaw = (gems < maxBet ? gems : maxBet).toDouble();
    final cap = capRaw < minB ? minB + 20 : capRaw; // never below min
    final canBet = gems >= minBet;
    final safeBet = _bet.clamp(minB, cap);

    return _Frame(
      border: const Color(0xFFFCD34D), bg: const Color(0xFFFFFBEB),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.trendingUp, color: AppColors.amber, size: 20),
              const SizedBox(width: 8),
              Text(t.t('wager.title'),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF78350F))),
              const Spacer(),
              Icon(LucideIcons.gem, color: AppColors.amber, size: 14),
              const SizedBox(width: 4),
              Text('$gems',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF78350F))),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            dailyGoal > 1 ? t.tp('wager.description', {'n': '$dailyGoal'}) : t.t('wager.descriptionOne'),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: safeBet,
                  min: minB,
                  max: cap,
                  divisions: 10,
                  label: '${safeBet.toInt()}',
                  activeColor: AppColors.amber,
                  onChanged: canBet ? (v) => setState(() => _bet = v) : null,
                ),
              ),
              const SizedBox(width: 8),
              Text('${safeBet.toInt()} 💎',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF78350F))),
            ],
          ),
          const SizedBox(height: 4),
          if (!canBet)
            Text(t.tp('wager.minGems', {'n': '$minBet'}),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFE11D48)))
          else
            SizedBox(
              height: 44,
              child: FilledButton(
                onPressed: _placing ? null : _place,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.amber,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  _placing ? 'Placing…' : 'Bet ${safeBet.toInt()} gems — win ${(safeBet.toInt()) * 2}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.border, required this.bg, required this.child});
  final Color border;
  final Color bg;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 2),
      ),
      child: child,
    );
  }
}
