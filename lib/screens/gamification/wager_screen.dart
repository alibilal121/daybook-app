import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/extra_api.dart';
import '../../core/i18n/l10n.dart';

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
    if (_placing) return;
    setState(() => _placing = true);
    final api = context.read<ExtraApi>();
    final res = await api.placeWager(xp: _xp, lessonsTarget: _lessons);
    if (mounted) {
      setState(() => _placing = false);
      final ok = res['success'] == true;
      final msg = ok
          ? context.t('auto.wager_placed')
          : ((res['error'] as String?) ?? context.t('auto.failed_to_place_wager'));
      final c = DbColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: ok ? c.success : c.danger,
        ),
      );
      if (ok) _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final active = _today != null && _today!['active'] == true;

    return Scaffold(
      appBar: AppBar(title: Text(context.t('auto.daily_wager'))),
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
                          Text(context.t('auto.wager_active'),
                              style: DbType.titleLg.copyWith(color: c.primaryFg)),
                          const SizedBox(height: DbSpace.x2),
                          Text(
                            context.t('ui.target_lessons', {'v0': (_today!['lessons_target'] ?? '-').toString()}),
                            style: DbType.body.copyWith(color: c.primaryFg),
                          ),
                          Text(
                            context.t('ui.stake_xp', {'v0': (_today!['xp'] ?? '-').toString()}),
                            style: DbType.body.copyWith(color: c.primaryFg),
                          ),
                          const SizedBox(height: DbSpace.x2),
                          Text(
                            context.t('auto.complete_your_target_today_to_double_your_stake'),
                            style: DbType.caption
                                .copyWith(color: c.primaryFg.withValues(alpha: 0.8)),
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
                          Text(context.t('auto.place_todays_wager'), style: DbType.titleLg.copyWith(color: c.text)),
                          const SizedBox(height: DbSpace.x2),
                          Text(
                            context.t('auto.bet_xp_on_yourself_complete_the_target_win_double_miss_it_lo'),
                            style: DbType.caption.copyWith(color: c.textMuted),
                          ),
                          const SizedBox(height: DbSpace.x5),
                          Text(context.t('ui.stake_xp', {'v0': (_xp).toString()}), style: DbType.body.copyWith(color: c.text)),
                          Slider(
                            min: 10,
                            max: 100,
                            divisions: 9,
                            value: _xp.toDouble(),
                            label: '$_xp',
                            onChanged: (v) => setState(() => _xp = v.round()),
                          ),
                          const SizedBox(height: DbSpace.x3),
                          Text(context.t('ui.target_lessons', {'v0': (_lessons).toString()}), style: DbType.body.copyWith(color: c.text)),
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
                            label: _placing ? context.t('auto.placing') : context.t('ui.place_wager_xp', {'v0': (_xp).toString()}),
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
