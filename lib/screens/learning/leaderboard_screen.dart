import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../providers/learning_provider.dart';
import '../../theme/daybook_theme.dart';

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
    final p = DaybookPalette.of(context);

    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: Consumer<LearningProvider>(
          builder: (context, lp, _) {
            final lb = lp.leaderboard;

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 40 : 24,
                    vertical: wide ? 32 : 24,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: Icon(Icons.arrow_back_rounded,
                                    color: p.ink),
                                splashRadius: 22,
                              ),
                              const SizedBox(width: 4),
                              Text('RANKINGS',
                                  style: DaybookText.dateLine(p.slate)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(daybookDateLine(),
                              style: DaybookText.dateLine(p.slate)),
                          const SizedBox(height: 10),
                          Text('Leaderboard',
                              style: DaybookText.sectionTitle(p.ink)),
                          const SizedBox(height: 6),
                          Text(
                            lb?.title ?? 'Top learners this week',
                            style: DaybookText.body(p.slate),
                          ),
                          const SizedBox(height: 24),
                          if (lb == null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 60),
                              child: Center(
                                child: CircularProgressIndicator(color: p.pine),
                              ),
                            )
                          else if (lb.entries.isEmpty)
                            DaybookCard(
                              padding: const EdgeInsets.all(32),
                              child: Center(
                                child: Text('No entries yet.',
                                    style: DaybookText.body(p.slate)),
                              ),
                            )
                          else ...[
                            // Top 3 highlighted
                            ...lb.entries.take(3).toList().asMap().entries.map(
                                  (e) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _TopEntry(
                                      rank: e.value.rank,
                                      username: e.value.username,
                                      xp: e.value.totalXp,
                                      streak: e.value.streak,
                                      palette: p,
                                      isMe: e.value.rank == lb.userRank,
                                    ),
                                  ),
                                ),

                            if (lb.entries.length > 3) ...[
                              const SizedBox(height: 8),
                              Text('EVERYONE ELSE',
                                  style: DaybookText.dateLine(p.slate)),
                              const SizedBox(height: 12),
                              ...lb.entries.skip(3).map(
                                    (e) => Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: _RowEntry(
                                        rank: e.rank,
                                        username: e.username,
                                        xp: e.totalXp,
                                        palette: p,
                                        isMe: e.rank == lb.userRank,
                                      ),
                                    ),
                                  ),
                            ],
                          ],
                          const SizedBox(height: 24),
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
    required this.palette,
    this.isMe = false,
  });
  final int rank;
  final String username;
  final int xp;
  final int streak;
  final DaybookPalette palette;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    Color accent;
    String medal;
    if (rank == 1) {
      accent = DaybookTracks.amber;
      medal = '🥇';
    } else if (rank == 2) {
      accent = const Color(0xFFB0BEC5);
      medal = '🥈';
    } else {
      accent = const Color(0xFFCD7F32);
      medal = '🥉';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isMe
              ? palette.pine.withValues(alpha: 0.6)
              : accent.withValues(alpha: 0.4),
          width: isMe ? 2 : 1.5,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Center(
              child: Text(medal, style: const TextStyle(fontSize: 32)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      username,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: palette.ink,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: palette.pine,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'YOU',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '$xp XP',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: DaybookTracks.amber,
                      ),
                    ),
                    if (streak > 0) ...[
                      const SizedBox(width: 10),
                      Text(
                        '🔥 $streak',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.slate,
                        ),
                      ),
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
    required this.palette,
    this.isMe = false,
  });
  final int rank;
  final String username;
  final int xp;
  final DaybookPalette palette;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isMe ? palette.pine.withValues(alpha: 0.06) : palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMe ? palette.pine.withValues(alpha: 0.4) : palette.line,
          width: isMe ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: palette.slate,
              ),
            ),
          ),
          Expanded(
            child: Text(
              username,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: palette.ink,
              ),
            ),
          ),
          Text(
            '$xp XP',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DaybookTracks.amber,
            ),
          ),
        ],
      ),
    );
  }
}
