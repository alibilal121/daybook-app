import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/speaking.dart';
import '../../providers/speaking_provider.dart';
import '../../widgets/media/duo_image.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../core/rewards/rewards_service.dart';
import '../../core/i18n/l10n.dart';

class SpeakingListScreen extends StatefulWidget {
  const SpeakingListScreen({super.key});

  @override
  State<SpeakingListScreen> createState() => _SpeakingListScreenState();
}

class _SpeakingListScreenState extends State<SpeakingListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SpeakingProvider>().loadPrompts(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(context.t('practice.speaking')),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.history),
            tooltip: context.t('auto.past_submissions'),
            onPressed: () => Navigator.pushNamed(context, '/speaking/review'),
          ),
        ],
      ),
      body: Consumer<SpeakingProvider>(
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
                          context
                              .t('auto.record_yourself_get_scored_by_our_team'),
                          style: DbType.body.copyWith(color: c.textMuted),
                        ),
                        const SizedBox(height: DbSpace.x6),
                        AnimatedSwitcher(
                          duration: DbMotion.base,
                          switchInCurve: DbMotion.easeOut,
                          switchOutCurve: DbMotion.easeIn,
                          child: sp.loading && sp.prompts.isEmpty
                              ? const Padding(
                                  key: ValueKey('loading'),
                                  padding: EdgeInsets.symmetric(
                                      vertical: DbSpace.x2),
                                  child:
                                      DbListSkeleton(rows: 4, showAvatar: true),
                                )
                              : sp.prompts.isEmpty
                                  ? Padding(
                                      key: const ValueKey('empty'),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: DbSpace.x8),
                                      child: sp.promptsFailed
                                          ? DbEmptyState(
                                              icon: LucideIcons.wifiOff,
                                              title: context.t(
                                                  'auto.couldnt_load_prompts'),
                                              body: context.t(
                                                  'auto.check_your_connection_and_try_again'),
                                              actionLabel:
                                                  context.t('common.retry'),
                                              onAction: () =>
                                                  sp.loadPrompts(force: true),
                                            )
                                          : DbEmptyState(
                                              icon: LucideIcons.mic,
                                              title: context.t(
                                                  'auto.no_speaking_prompts_yet'),
                                              body: context.t(
                                                  'auto.new_prompts_will_appear_as_you_progress'),
                                            ),
                                    )
                                  : Column(
                                      key: const ValueKey('loaded'),
                                      children: [
                                        for (final pr in sp.prompts)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: DbSpace.x3),
                                            child: _PromptCard(
                                              prompt: pr,
                                              onTap: () => Navigator.pushNamed(
                                                context,
                                                '/speaking/prompt',
                                                arguments: {'promptId': pr.id},
                                              ).then((_) =>
                                                  sp.loadPrompts(force: true)),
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

class _PromptCard extends StatelessWidget {
  final SpeakingPrompt prompt;
  final VoidCallback onTap;

  const _PromptCard({required this.prompt, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final color = prompt.bestScore >= 4
        ? c.success
        : prompt.attempts > 0
            ? c.warning
            : c.primary;

    return DbCard(
      onTap: onTap,
      borderColor: color,
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      child: Row(
        children: [
          if (prompt.imageUrl != null)
            Padding(
              padding: const EdgeInsets.only(right: DbSpace.x3),
              child: DuoImage(
                src: prompt.imageUrl,
                width: 56,
                height: 56,
                radius: DbRadius.rMd,
              ),
            )
          else
            Container(
              width: 56,
              height: 56,
              margin: const EdgeInsets.only(right: DbSpace.x3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: DbRadius.rMd,
              ),
              child: const EryduArt('microphone', size: 43, fallback: '🎤'),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prompt.targetText,
                  style: DbType.heading.copyWith(color: c.text, fontSize: 20),
                ),
                const SizedBox(height: 2),
                Text(
                  prompt.translation,
                  style: DbType.caption.copyWith(color: c.textMuted),
                ),
                if (prompt.pronunciationHint != null) ...[
                  const SizedBox(height: DbSpace.x1),
                  Text(
                    prompt.pronunciationHint!,
                    style: DbType.label.copyWith(
                      color: c.textFaint,
                      fontStyle: FontStyle.italic,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: DbSpace.x2),
                Row(
                  children: [
                    if (prompt.attempts > 0) ...[
                      DbPill(
                        icon: LucideIcons.mic,
                        label:
                            context.t('ui.attempt', {'v0': (prompt.attempts).toString()}),
                        color: c.primary,
                      ),
                      const SizedBox(width: DbSpace.x2),
                    ],
                    if (prompt.bestScore > 0)
                      DbPill(
                        icon: LucideIcons.star,
                        label: context.t('ui.best_5', {'v0': (prompt.bestScore).toString()}),
                        color: c.warning,
                      )
                    else
                      DbPill(
                        icon: LucideIcons.star,
                        label:
                            context.t('ui.xp', {'v0': (RewardsService.instance.get('speaking_grade_base', prompt.xpReward)).toString()}),
                        color: c.warning,
                      ),
                  ],
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, color: color, size: 24),
        ],
      ),
    );
  }
}
