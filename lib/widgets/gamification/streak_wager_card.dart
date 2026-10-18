import '../../core/i18n/l10n.dart';
import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/api_client.dart';
import '../../providers/locale_provider.dart';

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
            .showSnackBar(SnackBar(content: Text(context.t('ui.failed'))));
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _state == null) return const SizedBox.shrink();
    final t = context.watch<LocaleProvider>().strings;
    final c = DbColors.of(context);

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
          border: c.warning,
          bg: c.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const EryduArt('flame', size: 27, fallback: '🔥'),
                  const SizedBox(width: 8),
                  Text(t.t('game.streakWager'),
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: c.text)),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: c.warning.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('$bet 💎',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: c.warning)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(context.t('common.lessonsRatio', {'done': (lessonsDone).toString(), 'goal': (goal).toString()}),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.textMuted)),
                  const Spacer(),
                  Text(context.t('ui.win', {'v0': (bet * 2).toString()}),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.textMuted)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 8,
                  backgroundColor: c.border,
                  color: c.warning,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                  context.t('ui.complete_lesson_today_to_win_your_bet_back_doubled', {'v0': (goal).toString()}),
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.textMuted)),
            ],
          ),
        );
      }

      if (status == 'won') {
        return _Frame(
          border: c.success.withValues(alpha: 0.5),
          bg: c.success.withValues(alpha: 0.12),
          child: Row(
            children: [
              const EryduArt('check', size: 39, fallback: '✅'),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.t('auto.wager_won'),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: c.success)),
                    const SizedBox(height: 2),
                    Text(t.t('auto.come_back_tomorrow_for_a_new_one'),
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        );
      }

      if (status == 'lost') {
        return _Frame(
          border: c.danger.withValues(alpha: 0.4),
          bg: c.danger.withValues(alpha: 0.12),
          child: Row(
            children: [
              Icon(LucideIcons.x, color: c.danger, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.t('game.wagerLost'),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: c.danger)),
                    const SizedBox(height: 2),
                    Text(
                        t.t(
                            'auto.try_again_tomorrow_smaller_bet_bigger_chance'),
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.textMuted)),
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
      border: c.warning,
      bg: c.warning.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.trendingUp, color: c.warning, size: 20),
              const SizedBox(width: 8),
              Text(t.t('wager.title'),
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: c.warning)),
              const Spacer(),
              const EryduArt('gem', size: 20, fallback: '💎'),
              const SizedBox(width: 4),
              Text('$gems',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: c.warning)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            dailyGoal > 1
                ? t.tp('wager.description', {'n': '$dailyGoal'})
                : t.t('wager.descriptionOne'),
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: c.textMuted),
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
                  activeColor: c.warning,
                  onChanged: canBet ? (v) => setState(() => _bet = v) : null,
                ),
              ),
              const SizedBox(width: 8),
              Text('${safeBet.toInt()} 💎',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: c.warning)),
            ],
          ),
          const SizedBox(height: 4),
          if (!canBet)
            Text(t.tp('wager.minGems', {'n': '$minBet'}),
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: c.danger))
          else
            SizedBox(
              height: 44,
              child: FilledButton(
                onPressed: _placing ? null : _place,
                style: FilledButton.styleFrom(
                  backgroundColor: c.warning,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  _placing
                      ? t.t('auto.placing_2')
                      : context.t('ui.bet_gems_win', {'v0': (safeBet.toInt()).toString(), 'v1': ((safeBet.toInt()) * 2).toString()}),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13),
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
