import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../providers/learning_provider.dart';
import '../../core/i18n/l10n.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LearningProvider>().loadLeaderboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('leaderboard.title'))),
      body: SafeArea(
        child: Consumer<LearningProvider>(
          builder: (context, lp, _) {
            final lb = lp.leaderboard;

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                    vertical: wide ? DbSpace.x8 : DbSpace.x5,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.t('leaderboard.title'),
                              style: DbType.heading.copyWith(color: c.text)),
                          const SizedBox(height: DbSpace.x1 + 2),
                          Text(
                            lb?.title ??
                                context.t('auto.top_learners_this_week'),
                            style: DbType.body.copyWith(color: c.textMuted),
                          ),
                          const SizedBox(height: DbSpace.x6),
                          AnimatedSwitcher(
                            duration: DbMotion.base,
                            switchInCurve: DbMotion.easeOut,
                            switchOutCurve: DbMotion.easeIn,
                            child: lb == null
                                ? const Padding(
                                    key: ValueKey('loading'),
                                    padding: EdgeInsets.symmetric(
                                        vertical: DbSpace.x2),
                                    child: DbListSkeleton(
                                        rows: 6, showAvatar: true),
                                  )
                                : lb.entries.isEmpty
                                    ? DbEmptyState(
                                        key: const ValueKey('empty'),
                                        icon: LucideIcons.trophy,
                                        title: context.t('auto.no_entries_yet'),
                                        body: context.t(
                                            'auto.rankings_will_appear_once_learners_start_earning_xp'),
                                      )
                                    : Column(
                                        key: const ValueKey('loaded'),
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          ...lb.entries
                                              .take(3)
                                              .toList()
                                              .asMap()
                                              .entries
                                              .map(
                                                (e) => Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          bottom: DbSpace.x3),
                                                  child: _TopEntry(
                                                    rank: e.value.rank,
                                                    username: e.value.username,
                                                    xp: e.value.totalXp,
                                                    streak: e.value.streak,
                                                    isMe: e.value.rank ==
                                                        lb.userRank,
                                                  ),
                                                ),
                                              ),
                                          if (lb.entries.length > 3) ...[
                                            const SizedBox(height: DbSpace.x2),
                                            Text(context.t('ui.everyone_else').toUpperCase(),
                                                style: DbType.label.copyWith(
                                                    color: c.textMuted)),
                                            const SizedBox(height: DbSpace.x3),
                                            ...lb.entries.skip(3).map(
                                                  (e) => Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            bottom: DbSpace.x2),
                                                    child: _RowEntry(
                                                      rank: e.rank,
                                                      username: e.username,
                                                      xp: e.totalXp,
                                                      isMe:
                                                          e.rank == lb.userRank,
                                                    ),
                                                  ),
                                                ),
                                          ],
                                        ],
                                      ),
                          ),
                          const SizedBox(height: DbSpace.x6),
                        ],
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
}

class _TopEntry extends StatelessWidget {
  const _TopEntry({
    required this.rank,
    required this.username,
    required this.xp,
    required this.streak,
    this.isMe = false,
  });
  final int rank;
  final String username;
  final int xp;
  final int streak;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    Color accent;
    String medal;
    if (rank == 1) {
      accent = c.warning;
      medal = '🥇';
    } else if (rank == 2) {
      accent = const Color(0xFFB0BEC5);
      medal = '🥈';
    } else {
      accent = const Color(0xFFCD7F32);
      medal = '🥉';
    }

    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x4),
      borderColor: isMe
          ? c.primary.withValues(alpha: 0.6)
          : accent.withValues(alpha: 0.4),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Center(child: EryduBadgeIcon(medal, size: 43)),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(username,
                        style: DbType.titleLg
                            .copyWith(color: c.text, fontSize: 16)),
                    if (isMe) ...[
                      const SizedBox(width: DbSpace.x2),
                      DbPill(
                          label: context.t('leaderboard.you').toUpperCase(),
                          color: c.primary,
                          filled: true),
                    ],
                  ],
                ),
                const SizedBox(height: DbSpace.x1),
                Row(
                  children: [
                    Text(
                      context.t('ui.xp_c8e5f6', {'v0': (xp).toString()}),
                      style: DbType.caption.copyWith(
                          color: c.warning, fontWeight: FontWeight.w700),
                    ),
                    if (streak > 0) ...[
                      const SizedBox(width: DbSpace.x2 + 2),
                      const EryduArt('flame', size: 19, fallback: '🔥'),
                      const SizedBox(width: 2),
                      Text('$streak',
                          style: DbType.caption.copyWith(
                              color: c.textMuted, fontWeight: FontWeight.w600)),
                    ],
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

class _RowEntry extends StatelessWidget {
  const _RowEntry({
    required this.rank,
    required this.username,
    required this.xp,
    this.isMe = false,
  });
  final int rank;
  final String username;
  final int xp;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.symmetric(
          horizontal: DbSpace.x4, vertical: DbSpace.x3),
      color: isMe ? c.primarySubtle : c.surface,
      borderColor: isMe ? c.primary.withValues(alpha: 0.4) : c.border,
      radius: DbRadius.md,
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '$rank',
              style: DbType.body
                  .copyWith(color: c.textMuted, fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            child: Text(username,
                style: DbType.body
                    .copyWith(color: c.text, fontWeight: FontWeight.w600)),
          ),
          Text(
            context.t('ui.xp_c8e5f6', {'v0': (xp).toString()}),
            style: DbType.caption
                .copyWith(color: c.warning, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
