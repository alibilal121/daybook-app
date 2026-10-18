import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../widgets/db/db.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';

class LedgerTab extends StatefulWidget {
  const LedgerTab({super.key});
  @override
  State<LedgerTab> createState() => _LedgerTabState();
}

class _LedgerTabState extends State<LedgerTab> {
  bool _loading = true;
  bool _error = false;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = false; });
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/learning/profile/stats');
      if (!mounted) return;
      setState(() {
        _stats = r.data is Map ? Map<String, dynamic>.from(r.data as Map) : {};
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = true; });
    }
  }

  int _i(String k) => (_stats[k] as num?)?.toInt() ?? 0;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (_loading) {
      child = const _LedgerSkeleton(key: ValueKey('loading'));
    } else if (_error) {
      child = _LedgerError(key: const ValueKey('error'), onRetry: _load);
    } else {
      child = _LedgerBody(key: const ValueKey('loaded'), stats: _stats, i: _i);
    }
    return AnimatedSwitcher(
      duration: DbMotion.base,
      switchInCurve: DbMotion.easeOut,
      switchOutCurve: DbMotion.easeIn,
      child: child,
    );
  }
}

class _LedgerError extends StatelessWidget {
  const _LedgerError({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DbEmptyState(
      icon: LucideIcons.cloudOff,
      title: context.t('auto.couldnt_load_your_stats'),
      body: context.t('auto.check_your_connection_and_try_again'),
      actionLabel: context.t('common.retry'),
      onAction: onRetry,
    );
  }
}

class _LedgerSkeleton extends StatelessWidget {
  const _LedgerSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        DbSpace.x4, DbSpace.x4, DbSpace.x4, DbSpace.x4 + kBottomNavReserve,
      ),
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        DbStatGridSkeleton(count: 4, height: 96),
        SizedBox(height: DbSpace.x4),
        DbListSkeleton(rows: 4, showAvatar: false),
      ],
    );
  }
}

class _LedgerBody extends StatelessWidget {
  const _LedgerBody({super.key, required this.stats, required this.i});
  final Map<String, dynamic> stats;
  final int Function(String) i;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final league = stats['league'];
    final leagueName = league is Map ? league['name']?.toString() : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16 + kBottomNavReserve),
      children: [
        // ── Big stats row ──
        LayoutBuilder(builder: (context, constraints) {
          final cols = constraints.maxWidth >= 720 ? 4 : 2;
          return GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.15,
            children: [
              _BigStat(
                icon: LucideIcons.star,
                iconColor: c.warning,
                label: context.t('profile.totalXp').toUpperCase(),
                value: _thousands(i('totalXp')),
              ),
              _BigStat(
                icon: LucideIcons.flame,
                iconColor: c.accent,
                label: context.t('ledger.currentStreak').toUpperCase(),
                value: '${i('streak')} ${i('streak') == 1 ? "day" : "days"}',
              ),
              _BigStat(
                icon: LucideIcons.trophy,
                iconColor: c.warning,
                label: context.t('profile.longestStreak').toUpperCase(),
                value: '${i('longestStreak')}',
              ),
              _BigStat(
                icon: LucideIcons.crosshair,
                iconColor: c.primary,
                label: context.t('profile.activeDays').toUpperCase(),
                value: '${i('activeDays')}',
              ),
            ],
          );
        }),
        const SizedBox(height: 16),

        // ── Breakdown card ──
        DbCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Text(
                  context.t('ledger.activityBreakdown'),
                  style: DbType.title.copyWith(color: c.text),
                ),
              ),
              Divider(height: 1, color: c.border),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _Row(
                      icon: LucideIcons.graduationCap,
                      iconColor: c.primary,
                      label: context.t('ledger.lessonsCompleted'),
                      value: i('lessonsCompleted'),
                    ),
                    const SizedBox(height: 14),
                    _Row(
                      icon: LucideIcons.bookOpen,
                      iconColor: c.primary,
                      label: context.t('ledger.unitsCompleted'),
                      value: i('unitsCompleted'),
                    ),
                    const SizedBox(height: 14),
                    _Row(
                      icon: LucideIcons.star,
                      iconColor: c.warning,
                      label: context.t('profile.wordsLearned'),
                      value: i('wordsLearned'),
                    ),
                    const SizedBox(height: 14),
                    _Row(
                      icon: LucideIcons.trophy,
                      iconColor: c.warning,
                      label: context.t('ledger.achievementsUnlocked'),
                      value: i('achievementsUnlocked'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── League banner ──
        if (leagueName != null && leagueName.isNotEmpty) ...[
          const SizedBox(height: 16),
          DbCard(
            color: c.warning,
            borderColor: c.warning,
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Icon(LucideIcons.trophy, size: 28, color: Colors.white),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('auto.current_league').toUpperCase(),
                      style: DbType.label.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      leagueName,
                      style: DbType.titleLg.copyWith(
                        color: Colors.white,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

String _thousands(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

class _BigStat extends StatelessWidget {
  const _BigStat({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              borderRadius: DbRadius.rMd,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const Spacer(),
          Text(
            value,
            style: DbType.display.copyWith(
              color: c.text,
              fontSize: 22,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: DbType.caption.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final Color iconColor;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DbSpace.x5, vertical: DbSpace.x3,
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              borderRadius: DbRadius.rMd,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Text(
              label,
              style: DbType.body.copyWith(color: c.text),
            ),
          ),
          Text(
            '$value',
            style: DbType.numeric.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: c.text,
            ),
          ),
        ],
      ),
    );
  }
}
