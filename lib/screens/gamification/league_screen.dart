import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../models/league.dart';
import '../../providers/league_provider.dart';
import '../../core/i18n/l10n.dart';

// League tiers keep their own identity colors — these aren't decoration,
// they're the thing the screen is about (bronze/silver/gold/...).
const _leagueColors = {
  'Bronze': Color(0xFFCD7F32),
  'Silver': Color(0xFFB0BEC5),
  'Gold': Color(0xFFFFC800),
  'Sapphire': Color(0xFF1CB0F6),
  'Ruby': Color(0xFFFF4B4B),
  'Emerald': Color(0xFF58CC02),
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

class LeagueScreen extends StatefulWidget {
  const LeagueScreen({super.key});

  @override
  State<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends State<LeagueScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LeagueProvider>().load(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('nav.league'))),
      body: SafeArea(
        child: Consumer<LeagueProvider>(
          builder: (context, lp, _) {
            final loading = lp.loading && lp.data.standings.isEmpty;
            final hasError = lp.error != null && lp.data.standings.isEmpty;
            final d = lp.data;

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return AnimatedSwitcher(
                  duration: DbMotion.base,
                  switchInCurve: DbMotion.easeOut,
                  switchOutCurve: DbMotion.easeIn,
                  child: loading
                      ? const _LeagueSkeleton(key: ValueKey('loading'))
                      : hasError
                          ? DbEmptyState(
                              key: const ValueKey('error'),
                              icon: LucideIcons.wifiOff,
                              title: context.t('auto.couldnt_load_your_league'),
                              body: lp.error,
                              actionLabel: context.t('common.retry'),
                              onAction: () => lp.load(force: true),
                            )
                          : SingleChildScrollView(
                              key: const ValueKey('loaded'),
                              padding: EdgeInsets.symmetric(
                                horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                                vertical: wide ? DbSpace.x8 : DbSpace.x5,
                              ),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 800),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Center(
                                        child: _LeagueBadge(
                                          league: d.league,
                                          weeklyXp: d.weeklyXp,
                                          myRank: d.myRank,
                                        ),
                                      ),
                                      const SizedBox(height: DbSpace.x6),
                                      _TrophyRoad(
                                          current: d.league,
                                          leagues: d.leagues),
                                      const SizedBox(height: DbSpace.x8),
                                      Row(
                                        children: [
                                          Text(
                                              context
                                                  .t('nav.leaderboard')
                                                  .toUpperCase(),
                                              style: DbType.label.copyWith(
                                                  color: c.textMuted)),
                                          const Spacer(),
                                          Text(
                                            context.t('auto.resets_monday'),
                                            style: DbType.caption
                                                .copyWith(color: c.textMuted),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: DbSpace.x3),
                                      ...d.standings.map((s) => Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: DbSpace.x2),
                                            child: _StandingRow(
                                              standing: s,
                                              promotionCutoff:
                                                  d.promotionCutoff,
                                              demotionCutoff: d.demotionCutoff,
                                            ),
                                          )),
                                      const SizedBox(height: DbSpace.x6),
                                      DbCard(
                                        padding:
                                            const EdgeInsets.all(DbSpace.x4),
                                        color: c.surfaceAlt,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _legendRow(
                                              c: c,
                                              color: c.success,
                                              text:
                                                  'Top ${d.promotionCutoff} promote to the next league',
                                            ),
                                            const SizedBox(height: DbSpace.x2),
                                            _legendRow(
                                              c: c,
                                              color: c.danger,
                                              text: context.t(
                                                  'auto.bottom_5_get_demoted_to_the_previous_league'),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: DbSpace.x6),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _legendRow(
      {required DbColors c, required Color color, required String text}) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: DbSpace.x3),
        Expanded(
          child: Text(text, style: DbType.caption.copyWith(color: c.textMuted)),
        ),
      ],
    );
  }
}

class _LeagueSkeleton extends StatelessWidget {
  const _LeagueSkeleton({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(DbSpace.x5),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        Center(
            child: DbShimmer(
                child: DbSkeletonBox(
                    width: 220, height: 220, radius: DbRadius.xxl))),
        const SizedBox(height: DbSpace.x6),
        const DbListSkeleton(rows: 5, showAvatar: false),
      ],
    );
  }
}

class _LeagueBadge extends StatelessWidget {
  final String league;
  final int weeklyXp;
  final int myRank;

  const _LeagueBadge({
    required this.league,
    required this.weeklyXp,
    required this.myRank,
  });

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final color = _leagueColors[league] ?? c.success;
    final emoji = _leagueEmojis[league] ?? '🏆';

    return Container(
      padding: const EdgeInsets.all(DbSpace.x6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: DbRadius.rXxl,
        border: Border.all(color: color, width: 3),
      ),
      child: Column(
        children: [
          EryduBadgeIcon(emoji, size: 88),
          const SizedBox(height: DbSpace.x2),
          Text(
            context.t('leaderboard.leagueLine', {'name': (league).toString()}),
            style: DbType.display.copyWith(color: color, fontSize: 26),
          ),
          const SizedBox(height: DbSpace.x3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _badgeStat(context.t('leaderboard.thisWeek').toUpperCase(),
                  '$weeklyXp XP', color),
              Container(
                  width: 1, height: 32, color: color.withValues(alpha: 0.3)),
              _badgeStat('YOUR RANK', '#$myRank', color),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badgeStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: color.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

class _TrophyRoad extends StatelessWidget {
  final String current;
  final List<String> leagues;

  const _TrophyRoad({required this.current, required this.leagues});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
          vertical: DbSpace.x4, horizontal: DbSpace.x2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: leagues.map((l) {
          final color = _leagueColors[l] ?? c.textFaint;
          final emoji = _leagueEmojis[l] ?? '🏆';
          final isCurrent = l == current;
          final currentIndex = leagues.indexOf(current);
          final thisIndex = leagues.indexOf(l);
          final isPast = thisIndex < currentIndex;

          return Column(
            children: [
              Container(
                width: isCurrent ? 52 : 40,
                height: isCurrent ? 52 : 40,
                decoration: BoxDecoration(
                  color: isCurrent || isPast
                      ? color.withValues(alpha: 0.15)
                      : c.surfaceAlt,
                  shape: BoxShape.circle,
                  border: isCurrent ? Border.all(color: color, width: 3) : null,
                ),
                child: Center(
                  child: EryduBadgeIcon(emoji, size: isCurrent ? 30 : 24),
                ),
              ),
              const SizedBox(height: DbSpace.x1),
              Text(
                l,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                  color: isCurrent || isPast ? color : c.textFaint,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _StandingRow extends StatelessWidget {
  final LeagueStanding standing;
  final int promotionCutoff;
  final int demotionCutoff;

  const _StandingRow({
    required this.standing,
    required this.promotionCutoff,
    required this.demotionCutoff,
  });

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isPromotion = standing.rank <= promotionCutoff;
    final isDemotion = standing.rank > demotionCutoff;

    Color bg = c.surface;
    Color border = c.border;

    if (standing.isMe) {
      bg = c.primarySubtle;
      border = c.primary;
    } else if (isPromotion) {
      border = c.success.withValues(alpha: 0.4);
    } else if (isDemotion) {
      border = c.danger.withValues(alpha: 0.4);
    }

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: DbSpace.x3 + 2, vertical: DbSpace.x3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: DbRadius.rMd,
        border: Border.all(color: border, width: standing.isMe ? 2 : 1),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '${standing.rank}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: standing.isMe ? c.primary : c.textMuted,
              ),
            ),
          ),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isPromotion
                  ? c.success
                  : isDemotion
                      ? c.danger
                      : c.border,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Row(
              children: [
                Text(
                  standing.username,
                  style: DbType.body.copyWith(
                    color: c.text,
                    fontWeight:
                        standing.isMe ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
                if (standing.isMe) ...[
                  const SizedBox(width: DbSpace.x2),
                  DbPill(
                      label: context.t('leaderboard.you').toUpperCase(),
                      color: c.primary,
                      filled: true),
                ],
              ],
            ),
          ),
          Text(
            context.t('ui.xp_c8e5f6', {'v0': (standing.weeklyXp).toString()}),
            style: DbType.caption
                .copyWith(color: c.warning, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
