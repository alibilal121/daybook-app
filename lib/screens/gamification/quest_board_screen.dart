import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/gamification.dart';
import '../../providers/gamification_provider.dart';
import '../../theme/daybook_theme.dart';
import 'package:daybook_app/widgets/db/db.dart';

class QuestBoardScreen extends StatefulWidget {
  const QuestBoardScreen({super.key});

  @override
  State<QuestBoardScreen> createState() => _QuestBoardScreenState();
}

class _QuestBoardScreenState extends State<QuestBoardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final gp = context.read<GamificationProvider>();
      gp.loadSummary(force: true);
      gp.loadQuests(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);

    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: Consumer<GamificationProvider>(
          builder: (context, gp, _) {
            final quests = gp.quests;
            final summary = gp.summary;
            final doneCount = quests.where((q) => q.completed).length;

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
                          // Back row
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: Icon(Icons.arrow_back_rounded,
                                    color: p.ink),
                                splashRadius: 22,
                              ),
                              const SizedBox(width: 4),
                              Text('DAILY QUESTS',
                                  style: DaybookText.dateLine(p.slate)),
                            ],
                          ),
                          const SizedBox(height: 12),

                          Text(daybookDateLine(),
                              style: DaybookText.dateLine(p.slate)),
                          const SizedBox(height: 10),
                          Text('Today\'s challenges',
                              style: DaybookText.sectionTitle(p.ink)),
                          const SizedBox(height: 6),
                          Text(
                            quests.isEmpty
                                ? 'Loading quests…'
                                : '$doneCount of ${quests.length} complete',
                            style: DaybookText.body(p.slate),
                          ),

                          const SizedBox(height: 20),

                          // Stats summary
                          if (summary != null)
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: p.line),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _miniStat('💎', '${summary.gems}', 'Gems', p),
                                  _miniStat(
                                      '🔥', '${summary.streak}', 'Streak', p),
                                  _miniStat(
                                      '⭐', '${summary.totalXp}', 'Total XP', p),
                                  _miniStat('❄️', '${summary.streakFreezes}',
                                      'Freezes', p),
                                ],
                              ),
                            ),

                          const SizedBox(height: 28),

                          Text('QUESTS', style: DaybookText.dateLine(p.slate)),
                          const SizedBox(height: 14),

                          if (quests.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 60),
                              child: Center(
                                child: CircularProgressIndicator(color: p.pine),
                              ),
                            )
                          else
                            ...quests.map((q) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _QuestCard(
                                    quest: q,
                                    palette: p,
                                  ),
                                )),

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

  Widget _miniStat(String icon, String value, String label, DaybookPalette p) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: p.ink,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: p.slate,
          ),
        ),
      ],
    );
  }
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({required this.quest, required this.palette});
  final Quest quest;
  final DaybookPalette palette;

  @override
  Widget build(BuildContext context) {
    final accent = quest.completed ? palette.pine : DaybookTracks.learn;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: quest.completed
              ? palette.pine.withValues(alpha: 0.4)
              : palette.line,
          width: quest.completed ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    quest.icon,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quest.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: palette.ink,
                      ),
                    ),
                    if (quest.description != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        quest.description!,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: palette.slate,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${quest.currentValue} / ${quest.targetValue}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '· +${quest.xpReward} XP',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: DaybookTracks.amber,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (quest.completed)
                Icon(
                  Icons.check_circle_rounded,
                  color: palette.pine,
                  size: 26,
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: quest.progress,
              minHeight: 6,
              backgroundColor: palette.line,
              valueColor: AlwaysStoppedAnimation(accent),
            ),
          ),
        ],
      ),
    );
  }
}
