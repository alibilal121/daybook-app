import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/gamification.dart';
import '../../providers/gamification_provider.dart';
import '../../theme/app_theme.dart' show daybookDateLine;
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
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: const Text('Daily quests')),
      body: SafeArea(
        child: Consumer<GamificationProvider>(
          builder: (context, gp, _) {
            final quests = gp.quests;
            final summary = gp.summary;
            final doneCount = quests.where((q) => q.completed).length;
            final loading = quests.isEmpty;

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
                          Text(daybookDateLine(), style: DbType.label.copyWith(color: c.textMuted)),
                          const SizedBox(height: DbSpace.x2 + 2),
                          Text("Today's challenges", style: DbType.heading.copyWith(color: c.text)),
                          const SizedBox(height: DbSpace.x1 + 2),
                          Text(
                            loading ? 'Loading quests…' : '$doneCount of ${quests.length} complete',
                            style: DbType.body.copyWith(color: c.textMuted),
                          ),
                          const SizedBox(height: DbSpace.x5),

                          if (summary != null)
                            DbCard(
                              padding: const EdgeInsets.all(DbSpace.x4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _miniStat(c, LucideIcons.gem, '${summary.gems}', 'Gems'),
                                  _miniStat(c, LucideIcons.flame, '${summary.streak}', 'Streak'),
                                  _miniStat(c, LucideIcons.star, '${summary.totalXp}', 'Total XP'),
                                  _miniStat(c, LucideIcons.snowflake, '${summary.streakFreezes}', 'Freezes'),
                                ],
                              ),
                            ),

                          const DbSectionHeader(title: 'Quests'),

                          AnimatedSwitcher(
                            duration: DbMotion.base,
                            switchInCurve: DbMotion.easeOut,
                            switchOutCurve: DbMotion.easeIn,
                            child: loading
                                ? const Padding(
                                    key: ValueKey('loading'),
                                    padding: EdgeInsets.symmetric(vertical: DbSpace.x2),
                                    child: DbListSkeleton(rows: 4, showAvatar: true),
                                  )
                                : Column(
                                    key: const ValueKey('loaded'),
                                    children: [
                                      for (final q in quests)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: DbSpace.x3),
                                          child: _QuestCard(quest: q),
                                        ),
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

  Widget _miniStat(DbColors c, IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 20, color: c.textMuted),
        const SizedBox(height: DbSpace.x1 + 2),
        Text(
          value,
          style: DbType.title.copyWith(color: c.text, fontSize: 16, letterSpacing: -0.4),
        ),
        Text(label, style: DbType.caption.copyWith(color: c.textMuted, fontSize: 10.5)),
      ],
    );
  }
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({required this.quest});
  final Quest quest;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final accent = quest.completed ? c.primary : c.info;

    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x4),
      borderColor: quest.completed ? c.primary.withValues(alpha: 0.4) : c.border,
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
                  borderRadius: DbRadius.rLg,
                ),
                child: Center(
                  child: Text(quest.icon, style: const TextStyle(fontSize: 22)),
                ),
              ),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quest.title, style: DbType.title.copyWith(color: c.text)),
                    if (quest.description != null) ...[
                      const SizedBox(height: 2),
                      Text(quest.description!, style: DbType.caption.copyWith(color: c.textMuted)),
                    ],
                    const SizedBox(height: DbSpace.x1),
                    Row(
                      children: [
                        Text(
                          '${quest.currentValue} / ${quest.targetValue}',
                          style: DbType.caption.copyWith(color: accent, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: DbSpace.x2),
                        Text(
                          '· +${quest.xpReward} XP',
                          style: DbType.caption.copyWith(color: c.warning, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (quest.completed)
                Icon(LucideIcons.checkCircle, color: c.primary, size: 26),
            ],
          ),
          const SizedBox(height: DbSpace.x3),
          ClipRRect(
            borderRadius: DbRadius.rSm,
            child: LinearProgressIndicator(
              value: quest.progress,
              minHeight: 6,
              backgroundColor: c.surfaceAlt,
              valueColor: AlwaysStoppedAnimation(accent),
            ),
          ),
        ],
      ),
    );
  }
}
