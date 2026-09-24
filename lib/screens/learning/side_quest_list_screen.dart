import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/side_quest.dart';
import '../../providers/side_quest_provider.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../core/rewards/rewards_service.dart';
import '../../core/i18n/l10n.dart';

class SideQuestListScreen extends StatefulWidget {
  const SideQuestListScreen({super.key});

  @override
  State<SideQuestListScreen> createState() => _SideQuestListScreenState();
}

class _SideQuestListScreenState extends State<SideQuestListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SideQuestProvider>().loadQuests(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('practice.sideQuests'))),
      body: Consumer<SideQuestProvider>(
        builder: (context, sp, _) {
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
                        Text(
                          context.t('auto.race_the_clock_earn_bonus_xp'),
                          style: DbType.body.copyWith(color: c.textMuted),
                        ),
                        const SizedBox(height: DbSpace.x6),
                        AnimatedSwitcher(
                          duration: DbMotion.base,
                          switchInCurve: DbMotion.easeOut,
                          switchOutCurve: DbMotion.easeIn,
                          child: sp.loading && sp.quests.isEmpty
                              ? const Padding(
                                  key: ValueKey('loading'),
                                  padding: EdgeInsets.symmetric(vertical: DbSpace.x2),
                                  child: DbListSkeleton(rows: 4, showAvatar: false),
                                )
                              : sp.quests.isEmpty
                                  ? Padding(
                                      key: const ValueKey('empty'),
                                      padding: const EdgeInsets.symmetric(vertical: DbSpace.x8),
                                      child: sp.questsFailed
                                          ? DbEmptyState(
                                              icon: LucideIcons.wifiOff,
                                              title: context.t('auto.couldnt_load_side_quests'),
                                              body: context.t('auto.check_your_connection_and_try_again'),
                                              actionLabel: context.t('common.retry'),
                                              onAction: () => sp.loadQuests(force: true),
                                            )
                                          : DbEmptyState(
                                              icon: LucideIcons.zap,
                                              title: context.t('auto.no_side_quests_yet'),
                                              body: context.t('auto.new_quests_will_appear_soon'),
                                            ),
                                    )
                                  : Column(
                                      key: const ValueKey('loaded'),
                                      children: [
                                        for (final q in sp.quests)
                                          Padding(
                                            padding: const EdgeInsets.only(bottom: DbSpace.x3),
                                            child: _QuestCard(
                                              quest: q,
                                              onTap: () async {
                                                await Navigator.pushNamed(
                                                  context,
                                                  '/side-quest',
                                                  arguments: {'questId': q.id},
                                                );
                                                if (context.mounted) {
                                                  sp.loadQuests(force: true);
                                                }
                                              },
                                            ),
                                          ),
                                      ],
                                    ),
                        ),
                        const SizedBox(height: DbSpace.x8),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _QuestCard extends StatelessWidget {
  final SideQuest quest;
  final VoidCallback onTap;

  const _QuestCard({required this.quest, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final color = quest.completed ? c.success : c.danger;

    return DbCard(
      onTap: onTap,
      borderColor: color,
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: DbRadius.rLg,
            ),
            child: Center(
              child: Text(quest.icon, style: const TextStyle(fontSize: 30)),
            ),
          ),
          const SizedBox(width: DbSpace.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        quest.title,
                        style: DbType.titleLg.copyWith(color: c.text),
                      ),
                    ),
                    if (quest.completed)
                      Icon(LucideIcons.checkCircle, color: c.success, size: 20),
                  ],
                ),
                if (quest.description.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    quest.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.caption.copyWith(color: c.textMuted),
                  ),
                ],
                const SizedBox(height: DbSpace.x2),
                Row(
                  children: [
                    DbPill(
                      icon: LucideIcons.timer,
                      label: '${quest.timeLimitSeconds}s',
                      color: c.info,
                    ),
                    const SizedBox(width: DbSpace.x2),
                    DbPill(
                      icon: LucideIcons.helpCircle,
                      label: '${quest.exerciseCount} Q',
                      color: c.textMuted,
                    ),
                    const SizedBox(width: DbSpace.x2),
                    DbPill(
                      icon: LucideIcons.star,
                      label: '+${RewardsService.instance.get('side_quest_base', quest.xpReward)} XP',
                      color: c.warning,
                    ),
                  ],
                ),
                if (quest.attempts > 0) ...[
                  const SizedBox(height: DbSpace.x2),
                  Text(
                    'Best score: ${quest.bestScore} · ${quest.attempts} attempt${quest.attempts == 1 ? "" : "s"}',
                    style: DbType.label.copyWith(color: c.textFaint, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, color: color, size: 26),
        ],
      ),
    );
  }
}
