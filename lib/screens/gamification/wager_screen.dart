import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/extra_api.dart';

class WagerScreen extends StatefulWidget {
  const WagerScreen({super.key});
  @override
  State<WagerScreen> createState() => _WagerScreenState();
}

class _WagerScreenState extends State<WagerScreen> {
  Map<String, dynamic>? _today;
  bool _loading = true;
  bool _placing = false;
  int _xp = 20;
  int _lessons = 3;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final api = context.read<ExtraApi>();
    final r = await api.wagerToday();
    if (mounted) {
      setState(() {
        _today = r;
        _loading = false;
      });
    }
  }

  Future<void> _place() async {
    setState(() => _placing = true);
    final api = context.read<ExtraApi>();
    final ok = await api.placeWager(xp: _xp, lessonsTarget: _lessons);
    if (mounted) {
      setState(() => _placing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Wager placed' : 'Failed to place wager')),
      );
      if (ok) _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final active = _today != null && _today!['active'] == true;

    return Scaffold(
      appBar: AppBar(title: const Text('Daily wager')),
      body: AnimatedSwitcher(
        duration: DbMotion.base,
        switchInCurve: DbMotion.easeOut,
        switchOutCurve: DbMotion.easeIn,
        child: _loading
            ? const Padding(
                key: ValueKey('loading'),
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 6),
              )
            : ListView(
                key: const ValueKey('loaded'),
                padding: const EdgeInsets.all(DbSpace.x4),
                children: [
                  if (active)
                    DbCard(
                      color: c.primary,
                      borderColor: c.primary,
                      padding: const EdgeInsets.all(DbSpace.x5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Wager active',
                              style: DbType.titleLg.copyWith(color: Colors.white)),
                          const SizedBox(height: DbSpace.x2),
                          Text(
                            'Target: ${_today!['lessons_target'] ?? '-'} lessons',
                            style: DbType.body.copyWith(color: Colors.white),
                          ),
                          Text(
                            'Stake: ${_today!['xp'] ?? '-'} XP',
                            style: DbType.body.copyWith(color: Colors.white),
                          ),
                          const SizedBox(height: DbSpace.x2),
                          Text(
                            'Complete your target today to double your stake.',
                            style: DbType.caption
                                .copyWith(color: Colors.white.withValues(alpha: 0.8)),
                          ),
                        ],
                      ),
                    )
                  else
                    DbCard(
                      padding: const EdgeInsets.all(DbSpace.x5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Place today's wager", style: DbType.titleLg.copyWith(color: c.text)),
                          const SizedBox(height: DbSpace.x2),
                          Text(
                            'Bet XP on yourself. Complete the target, win double. Miss it, lose the stake.',
                            style: DbType.caption.copyWith(color: c.textMuted),
                          ),
                          const SizedBox(height: DbSpace.x5),
                          Text('Stake: $_xp XP', style: DbType.body.copyWith(color: c.text)),
                          Slider(
                            min: 10,
                            max: 100,
                            divisions: 9,
                            value: _xp.toDouble(),
                            label: '$_xp',
                            onChanged: (v) => setState(() => _xp = v.round()),
                          ),
                          const SizedBox(height: DbSpace.x3),
                          Text('Target: $_lessons lessons', style: DbType.body.copyWith(color: c.text)),
                          Slider(
                            min: 1,
                            max: 10,
                            divisions: 9,
                            value: _lessons.toDouble(),
                            label: '$_lessons',
                            onChanged: (v) => setState(() => _lessons = v.round()),
                          ),
                          const SizedBox(height: DbSpace.x4),
                          DbButton(
                            label: _placing ? 'Placing...' : 'Place wager ($_xp XP)',
                            icon: LucideIcons.flame,
                            expand: true,
                            loading: _placing,
                            onPressed: _placing ? null : _place,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
