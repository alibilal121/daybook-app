import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/gamification.dart';
import '../../providers/gamification_provider.dart';
import '../../theme/app_theme.dart' show daybookDateLine;
import 'package:daybook_app/widgets/db/db.dart';
import '../../core/i18n/l10n.dart';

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
      appBar: AppBar(title: Text(context.t('auto.daily_quests'))),
      body: SafeArea(
        child: Consumer<GamificationProvider>(
          builder: (context, gp, _) {
            final quests = gp.quests;
            final summary = gp.summary;
            final doneCount = quests.where((q) => q.completed).length;
            final loading = gp.loadingQuests && quests.isEmpty;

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
                              daybookDateLine(Localizations.localeOf(context)
                                      .languageCode ==
                                  'ar'),
                              style: DbType.label.copyWith(color: c.textMuted)),
                          const SizedBox(height: DbSpace.x2 + 2),
                          Text(context.t('auto.todays_challenges'),
                              style: DbType.heading.copyWith(color: c.text)),
                          const SizedBox(height: DbSpace.x1 + 2),
                          Text(
                            loading
                                ? context.t('auto.loading_quests')
                                : (Localizations.localeOf(context)
                                            .languageCode ==
                                        'ar'
                                    ? 'أكملت $doneCount من ${quests.length}'
                                    : '$doneCount of ${quests.length} complete'),
                            style: DbType.body.copyWith(color: c.textMuted),
                          ),
                          const SizedBox(height: DbSpace.x5),
                          if (summary != null)
                            DbCard(
                              padding: const EdgeInsets.all(DbSpace.x4),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _miniStat(
                                      c,
                                      LucideIcons.gem,
                                      '${summary.gems}',
                                      context.t('game.gems')),
                                  _miniStat(
                                      c,
                                      LucideIcons.flame,
                                      '${summary.streak}',
                                      context.t('game.streak')),
                                  _miniStat(
                                      c,
                                      LucideIcons.star,
                                      '${summary.totalXp}',
                                      context.t('auto.total_xp')),
                                  _miniStat(
                                      c,
                                      LucideIcons.snowflake,
                                      '${summary.streakFreezes}',
                                      context.t('auto.freezes')),
                                ],
                              ),
                            ),
                          DbSectionHeader(title: context.t('auto.quests')),
                          AnimatedSwitcher(
                            duration: DbMotion.base,
                            switchInCurve: DbMotion.easeOut,
                            switchOutCurve: DbMotion.easeIn,
                            child: loading
                                ? const Padding(
                                    key: ValueKey('loading'),
                                    padding: EdgeInsets.symmetric(
                                        vertical: DbSpace.x2),
                                    child: DbListSkeleton(
                                        rows: 4, showAvatar: true),
                                  )
                                : quests.isEmpty
                                    ? DbEmptyState(
                                        key: const ValueKey('empty'),
                                        icon: LucideIcons.target,
                                        title:
                                            context.t('auto.no_quests_today'),
                                        body: context.t(
                                            'auto.check_back_tomorrow_for_new_challenges'),
                                      )
                                    : Column(
                                        key: const ValueKey('loaded'),
                                        children: [
                                          for (final q in quests)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: DbSpace.x3),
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
        EryduSymbol(icon: icon, size: 27, color: c.textMuted),
        const SizedBox(height: DbSpace.x1 + 2),
        Text(
          value,
          style: DbType.title
              .copyWith(color: c.text, fontSize: 16, letterSpacing: -0.4),
        ),
        Text(label,
            style: DbType.caption.copyWith(color: c.textMuted, fontSize: 10.5)),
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
      borderColor:
          quest.completed ? c.primary.withValues(alpha: 0.4) : c.border,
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
                  child: EryduBadgeIcon(quest.icon, size: 34),
                ),
              ),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quest.title,
                        style: DbType.title.copyWith(color: c.text)),
                    if (quest.description != null) ...[
                      const SizedBox(height: 2),
                      Text(quest.description!,
                          style: DbType.caption.copyWith(color: c.textMuted)),
                    ],
                    const SizedBox(height: DbSpace.x1),
                    Row(
                      children: [
                        Text(
                          '${quest.currentValue} / ${quest.targetValue}',
                          textDirection: TextDirection
                              .ltr, // "0 / 50" must not flip in Arabic
                          style: DbType.caption.copyWith(
                              color: accent, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: DbSpace.x2),
                        Text(
                          context.t('ui.xp_ac1902', {'v0': (quest.xpReward).toString()}),
                          textDirection: TextDirection.ltr,
                          style: DbType.caption.copyWith(
                              color: c.warning, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (quest.completed)
                const EryduArt('check', size: 33, fallback: '✅'),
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
