import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../core/rewards/rewards_service.dart';
import '../../models/side_quest.dart';
import '../../providers/locale_provider.dart';
import '../../providers/side_quest_provider.dart';
import '../../widgets/brand/erydu_icons.dart';
import '../../widgets/db/db.dart';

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
      if (!mounted) return;
      context.read<SideQuestProvider>().loadQuests(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final ar = lang == 'ar';
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(ar ? 'تحديات سريعة' : context.t('page.sideQuests'))),
      body: Consumer<SideQuestProvider>(
        builder: (context, sp, _) => RefreshIndicator(
          onRefresh: () => sp.loadQuests(force: true),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal:
                    constraints.maxWidth >= 700 ? DbSpace.x8 : DbSpace.x4,
                vertical: DbSpace.x4,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: c.primarySubtle,
                              borderRadius: DbRadius.rLg,
                            ),
                            child: Icon(LucideIcons.zap,
                                size: 22, color: c.primary),
                          ),
                          const SizedBox(width: DbSpace.x3),
                          Expanded(
                            child: Text(
                              ar
                                  ? 'تحديات قصيرة، وقت محدود، ومكافآت إضافية'
                                  : context.t('ui.quick_challenges_beat_the_clock_and_earn_xp'),
                              style: DbType.body.copyWith(
                                color: c.textMuted,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: DbSpace.x5),
                      AnimatedSwitcher(
                        duration: DbMotion.base,
                        child: sp.loading && sp.quests.isEmpty
                            ? const DbListSkeleton(
                                key: ValueKey('loading'),
                                rows: 3,
                                showAvatar: false,
                              )
                            : sp.quests.isEmpty
                                ? Padding(
                                    key: const ValueKey('empty'),
                                    padding:
                                        const EdgeInsets.only(top: DbSpace.x8),
                                    child: sp.questsFailed
                                        ? DbEmptyState(
                                            icon: LucideIcons.wifiOff,
                                            title: context.t(
                                                'auto.couldnt_load_side_quests'),
                                            body: context.t(
                                                'auto.check_your_connection_and_try_again'),
                                            actionLabel:
                                                context.t('common.retry'),
                                            onAction: () =>
                                                sp.loadQuests(force: true),
                                          )
                                        : DbEmptyState(
                                            icon: LucideIcons.zap,
                                            title: context
                                                .t('auto.no_side_quests_yet'),
                                            body: context.t(
                                                'auto.new_quests_will_appear_soon'),
                                          ),
                                  )
                                : Column(
                                    key: const ValueKey('loaded'),
                                    children: [
                                      for (final quest in sp.quests) ...[
                                        SideQuestCard(
                                          key: ValueKey('quest-${quest.id}'),
                                          quest: quest,
                                          lang: lang,
                                          onTap: () async {
                                            await Navigator.pushNamed(
                                              context,
                                              '/side-quest',
                                              arguments: {'questId': quest.id},
                                            );
                                            if (context.mounted) {
                                              sp.loadQuests(force: true);
                                            }
                                          },
                                        ),
                                        const SizedBox(height: DbSpace.x3),
                                      ],
                                    ],
                                  ),
                      ),
                      const SizedBox(height: DbSpace.x8),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact, responsive quest tile. All the content (including badges) is a
/// single tap target; soft accent colors indicate the activity, not failure.
class SideQuestCard extends StatelessWidget {
  const SideQuestCard({
    super.key,
    required this.quest,
    required this.lang,
    required this.onTap,
  });

  final SideQuest quest;
  final String lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final ar = lang == 'ar';
    final accent = quest.completed
        ? c.success
        : quest.icon == '🔥'
            ? c.warning
            : quest.icon == '💨'
                ? c.info
                : c.primary;
    final title = quest.localizedTitle(lang);
    final description = quest.localizedDescription(lang);
    final xp = RewardsService.instance.get('side_quest_base', quest.xpReward);
    TextDirection textDirection(String s) =>
        RegExp(r'[\u0600-\u06FF]').hasMatch(s)
            ? TextDirection.rtl
            : TextDirection.ltr;

    return Semantics(
      button: true,
      label: title,
      child: DbCard(
        onTap: onTap,
        padding: const EdgeInsets.all(DbSpace.x4),
        borderColor:
            quest.completed ? c.success.withValues(alpha: .4) : c.border,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .10),
                    borderRadius: DbRadius.rLg,
                  ),
                  child: Center(
                    child: EryduBadgeIcon(quest.icon, size: 27, color: accent),
                  ),
                ),
                const SizedBox(width: DbSpace.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              textDirection: textDirection(title),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: DbType.title.copyWith(
                                color: c.text,
                                fontWeight: FontWeight.w800,
                                height: 1.22,
                              ),
                            ),
                          ),
                          if (quest.completed) ...[
                            const SizedBox(width: 6),
                            Icon(LucideIcons.checkCircle2,
                                size: 18, color: c.success),
                          ],
                        ],
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textDirection: textDirection(description),
                          style: DbType.caption.copyWith(
                            color: c.textMuted,
                            height: 1.35,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? LucideIcons.chevronLeft
                        : LucideIcons.chevronRight,
                    size: 20,
                    color: c.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: DbSpace.x3),
            Wrap(
              spacing: DbSpace.x2,
              runSpacing: DbSpace.x2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: DbPill(
                    icon: LucideIcons.timer,
                    label: '${quest.timeLimitSeconds}s',
                    color: c.info,
                  ),
                ),
                DbPill(
                  icon: LucideIcons.listChecks,
                  label: ar
                      ? '${quest.exerciseCount} أسئلة'
                      : context.t('ui.questions', {'v0': (quest.exerciseCount).toString()}),
                  color: c.textMuted,
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: DbPill(
                    icon: LucideIcons.star,
                    label: context.t('ui.xp', {'v0': (xp).toString()}),
                    color: c.warning,
                  ),
                ),
              ],
            ),
            if (quest.attempts > 0) ...[
              const SizedBox(height: DbSpace.x2),
              Text(
                ar
                    ? 'أفضل نتيجة: ${quest.bestScore}'
                    : context.t('ui.best_score_attempts', {'v0': (quest.bestScore).toString(), 'v1': (quest.attempts).toString()}),
                style: DbType.caption.copyWith(
                  color: c.textFaint,
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
