import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/radio.dart';
import '../../providers/radio_provider.dart';
import '../../widgets/media/duo_image.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../core/rewards/rewards_service.dart';
import '../../core/i18n/l10n.dart';

class RadioListScreen extends StatefulWidget {
  const RadioListScreen({super.key});

  @override
  State<RadioListScreen> createState() => _RadioListScreenState();
}

class _RadioListScreenState extends State<RadioListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RadioProvider>().loadEpisodes(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('page.radio'))),
      body: Consumer<RadioProvider>(
        builder: (context, rp, _) {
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
                          context.t('auto.short_audio_stories_to_train_your_ear_2'),
                          style: DbType.body.copyWith(color: c.textMuted),
                        ),
                        const SizedBox(height: DbSpace.x6),
                        AnimatedSwitcher(
                          duration: DbMotion.base,
                          switchInCurve: DbMotion.easeOut,
                          switchOutCurve: DbMotion.easeIn,
                          child: rp.loading && rp.episodes.isEmpty
                              ? const Padding(
                                  key: ValueKey('loading'),
                                  padding: EdgeInsets.symmetric(vertical: DbSpace.x2),
                                  child: DbListSkeleton(rows: 4, showAvatar: true),
                                )
                              : rp.episodes.isEmpty
                                  ? Padding(
                                      key: const ValueKey('empty'),
                                      padding: const EdgeInsets.symmetric(vertical: DbSpace.x8),
                                      child: rp.episodesFailed
                                          ? DbEmptyState(
                                              icon: LucideIcons.wifiOff,
                                              title: context.t('auto.couldnt_load_episodes'),
                                              body: context.t('auto.check_your_connection_and_try_again'),
                                              actionLabel: context.t('common.retry'),
                                              onAction: () => rp.loadEpisodes(force: true),
                                            )
                                          : DbEmptyState(
                                              icon: LucideIcons.radio,
                                              title: context.t('auto.no_episodes_yet'),
                                              body: context.t('auto.new_radio_episodes_will_appear_soon'),
                                            ),
                                    )
                                  : Column(
                                      key: const ValueKey('loaded'),
                                      children: [
                                        for (final e in rp.episodes)
                                          Padding(
                                            padding: const EdgeInsets.only(bottom: DbSpace.x3),
                                            child: _EpisodeCard(
                                              episode: e,
                                              onTap: () => Navigator.pushNamed(
                                                context,
                                                '/radio/episode',
                                                arguments: {'episodeId': e.id},
                                              ).then((_) => rp.loadEpisodes(force: true)),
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

class _EpisodeCard extends StatelessWidget {
  final RadioEpisode episode;
  final VoidCallback onTap;

  const _EpisodeCard({required this.episode, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final color = episode.completed ? c.success : c.primary;

    return DbCard(
      onTap: onTap,
      borderColor: color,
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      child: Row(
        children: [
          Stack(
            children: [
              DuoImage(
                src: episode.coverImageUrl,
                width: 72,
                height: 72,
                radius: DbRadius.rMd,
              ),
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: Icon(
                    episode.completed ? LucideIcons.check : LucideIcons.play,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: DbSpace.x3 + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.radio, size: 12, color: color),
                    const SizedBox(width: DbSpace.x1),
                    Text(context.t('page.radio').toUpperCase(), style: DbType.label.copyWith(color: color, fontSize: 9.5)),
                  ],
                ),
                const SizedBox(height: DbSpace.x1),
                Text(episode.title, style: DbType.titleLg.copyWith(color: c.text, fontSize: 16)),
                if (episode.description.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    episode.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.caption.copyWith(color: c.textMuted),
                  ),
                ],
                const SizedBox(height: DbSpace.x2),
                Row(
                  children: [
                    DbPill(icon: LucideIcons.clock, label: episode.durationLabel, color: c.textMuted),
                    const SizedBox(width: DbSpace.x2),
                    DbPill(icon: LucideIcons.star, label: context.t('ui.xp', {'v0': (RewardsService.instance.get('radio_episode_complete', episode.xpReward)).toString()}), color: c.warning),
                  ],
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, color: color, size: 26),
        ],
      ),
    );
  }
}
