part of 'today_tab.dart';

const _leagueColors = {
  'Bronze': Color(0xFFCD7F32),
  'Silver': Color(0xFF9AA8B0),
  'Gold': Color(0xFFE6B400),
  'Sapphire': Color(0xFF1CB0F6),
  'Ruby': Color(0xFFFF4B4B),
  'Emerald': Color(0xFF34C759),
  'Diamond': Color(0xFF7B61FF),
};

const _leagueEmojis = {
  'Bronze': '🥉',
  'Silver': '🥈',
  'Gold': '🥇',
  'Sapphire': '💎',
  'Ruby': '❤️‍🔥',
  'Emerald': '💚',
  'Diamond': '💠',
};

class _LeagueCard extends StatefulWidget {
  const _LeagueCard({required this.tick});
  final int tick;

  @override
  State<_LeagueCard> createState() => _LeagueCardState();
}

class _LeagueCardState extends State<_LeagueCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(false));
  }

  @override
  void didUpdateWidget(covariant _LeagueCard old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) {
      final tick = widget.tick;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && tick == widget.tick) _fetch(true);
      });
    }
  }

  void _fetch(bool force) {
    if (!mounted) return;
    try {
      context.read<LeagueProvider>().load(force: force);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final d = context.watch<LeagueProvider>().data;
    if (d.standings.isEmpty) return const SizedBox.shrink();

    final tint = _leagueColors[d.league] ?? c.primary;
    final emoji = _leagueEmojis[d.league] ?? '🏆';
    final rank = d.myRank;
    final promo = rank > 0 && rank <= d.promotionCutoff;
    final demo = rank > d.demotionCutoff;

    final above = d.standings.where((s) => s.rank == rank - 1).toList();
    final gap = above.isEmpty ? 0 : above.first.weeklyXp - d.weeklyXp + 1;

    final (statusText, statusTint) = promo
        ? (
            dayTr(context, 'today.promotionZone', 'Promotion zone'),
            DayTone.green
          )
        : demo
            ? (dayTr(context, 'today.demotionZone', 'Danger zone'), DayTone.red)
            : (dayTr(context, 'today.safeZone', 'Keep going'), c.textMuted);

    return _Gap(
      child: DaySection(
        title: context.t('nav.league'),
        child: DayPressable(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LeagueScreen()),
          ),
          child: DaySurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: tint.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: tint.withValues(alpha: 0.5), width: 2),
                      ),
                      alignment: Alignment.center,
                      child: EryduBadgeIcon(emoji, size: 36),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.league,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.title.copyWith(
                              color: c.text,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.t('ui.xp_75b0c0', {'v0': (d.weeklyXp).toString(), 'v1': (context.t('leaderboard.thisWeek')).toString()}),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.caption.copyWith(color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '#$rank',
                          style: DbType.titleLg.copyWith(
                            color: tint,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          statusText,
                          style: DbType.caption.copyWith(
                            color: statusTint,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (gap > 0 && above.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.trendingUp, size: 15, color: tint),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _tx(context, 'today.xpToPass',
                                '{n} XP to pass {name}', {
                              'n': '$gap',
                              'name': above.first.username,
                            }),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DbType.caption.copyWith(
                              color: c.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Friends' activity ────────────────────────────────────────────────────
