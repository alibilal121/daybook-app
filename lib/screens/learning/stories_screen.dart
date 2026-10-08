import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/story.dart';
import '../../providers/content_provider.dart';
import '../../providers/learn_path_provider.dart';
import '../../widgets/media/story_cover.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../core/rewards/rewards_service.dart';
import '../../core/i18n/l10n.dart';

class StoriesScreen extends StatefulWidget {
  const StoriesScreen({super.key, this.courseId});
  final String? courseId;

  @override
  State<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  String? _cid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lp = context.read<LearnPathProvider>();
      _cid = widget.courseId ?? lp.path.active?.id;
      if (_cid != null) {
        context.read<ContentProvider>().loadStories(_cid!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('learn.stories'))),
      body: Consumer<ContentProvider>(
        builder: (context, cp, _) {
          Widget child;
          if (_cid == null) {
            child = DbEmptyState(
              key: const ValueKey('no-course'),
              icon: LucideIcons.bookmark,
              title: context.t('auto.no_active_course'),
            );
          } else if (cp.loadingStories && cp.storiesFor(_cid!).isEmpty) {
            child = const Padding(
              key: ValueKey('loading'),
              padding: EdgeInsets.all(DbSpace.x4),
              child: DbListSkeleton(rows: 5, showAvatar: true),
            );
          } else {
            final stories = cp.storiesFor(_cid!);
            if (stories.isEmpty) {
              child = cp.storiesFailed(_cid!)
                  ? DbEmptyState(
                      key: const ValueKey('error'),
                      icon: LucideIcons.wifiOff,
                      title: context.t('auto.couldnt_load_stories'),
                      body: context.t('auto.check_your_connection_and_try_again'),
                      actionLabel: context.t('common.retry'),
                      onAction: () =>
                          context.read<ContentProvider>().loadStories(_cid!, force: true),
                    )
                  : DbEmptyState(
                      key: const ValueKey('empty'),
                      icon: LucideIcons.bookmark,
                      title: context.t('learn.noStories'),
                      body: context.t('auto.stories_will_appear_here_soon'),
                    );
            } else {
              child = ListView.builder(
                key: const ValueKey('loaded'),
                padding: const EdgeInsets.all(DbSpace.x4),
                itemCount: stories.length,
                itemBuilder: (context, i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: DbSpace.x3),
                    child: _StoryCard(
                      story: stories[i],
                      onTap: !stories[i].available ? null : () => Navigator.pushNamed(
                        context,
                        '/story',
                        arguments: {'storyId': stories[i].id},
                      ),
                    ),
                  );
                },
              );
            }
          }

          return AnimatedSwitcher(
            duration: DbMotion.base,
            switchInCurve: DbMotion.easeOut,
            switchOutCurve: DbMotion.easeIn,
            child: child,
          );
        },
      ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.story, required this.onTap});
  final Story story;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return DbCard(
      onTap: onTap,
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      child: Row(
        children: [
          StoryCover(
            imageUrl: story.imageUrl, imageIndex: story.imageIndex, scene: story.scene, unitId: story.unitId,
            width: 72,
            height: 72,
            radius: DbRadius.rLg,
          ),
          const SizedBox(width: DbSpace.x3 + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(story.titleFor(ar), style: DbType.titleLg.copyWith(color: c.text, fontSize: 16)),
                if (story.descriptionFor(ar).isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    story.descriptionFor(ar),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.caption.copyWith(color: c.textMuted, height: 1.35),
                  ),
                ],
                const SizedBox(height: DbSpace.x2),
                Row(
                  children: [
                    DbPill(label: '+${RewardsService.instance.get('lesson_complete', story.xpReward)} XP', color: c.accent),
                    const SizedBox(width: DbSpace.x2),
                    if (!story.available) ...[
                      Icon(LucideIcons.lock, size: 14, color: c.textFaint),
                      const SizedBox(width: 4),
                    ] else if (story.completed) ...[
                      Icon(LucideIcons.check, size: 14, color: c.primary),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      story.unitOrder != null
                          ? '${context.t('course.unitLabel')} ${story.unitOrder}'
                          : 'Lvl ${story.difficulty}',
                      style: DbType.label.copyWith(color: c.textFaint),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, color: c.textFaint, size: 24),
        ],
      ),
    );
  }
}
