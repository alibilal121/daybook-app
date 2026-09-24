import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../models/social.dart';
import '../../providers/social_provider.dart';
import '../../widgets/db/db.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SocialProvider>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('auto.activity'))),
      body: SafeArea(
        child: Consumer<SocialProvider>(
          builder: (context, social, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return RefreshIndicator(
                  onRefresh: () => social.loadAll(),
                  color: c.primary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                      vertical: wide ? DbSpace.x8 : DbSpace.x5,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 700),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t('auto.recent_progress_from_you_and_your_friends'),
                              style: DbType.body.copyWith(color: c.textMuted),
                            ),
                            const SizedBox(height: DbSpace.x5),
                            AnimatedSwitcher(
                              duration: DbMotion.base,
                              switchInCurve: DbMotion.easeOut,
                              switchOutCurve: DbMotion.easeIn,
                              child: social.loading && social.feed.isEmpty
                                  ? const Padding(
                                      key: ValueKey('loading'),
                                      padding: EdgeInsets.symmetric(vertical: DbSpace.x2),
                                      child: DbListSkeleton(rows: 5, showAvatar: true),
                                    )
                                  : (social.error != null && social.feed.isEmpty)
                                      ? DbEmptyState(
                                          key: const ValueKey('error'),
                                          icon: LucideIcons.wifiOff,
                                          title: context.t('auto.couldnt_load_activity'),
                                          body: social.error,
                                          actionLabel: context.t('common.retry'),
                                          onAction: () => social.loadAll(),
                                        )
                                      : social.feed.isEmpty
                                      ? DbEmptyState(
                                          key: const ValueKey('empty'),
                                          icon: LucideIcons.messageSquare,
                                          title: context.t('auto.nothing_here_yet'),
                                          body: context.t('auto.complete_a_lesson_to_appear_in_the_feed'),
                                        )
                                      : Column(
                                          key: const ValueKey('loaded'),
                                          children: social.feed
                                              .map((a) => Padding(
                                                    padding: const EdgeInsets.only(bottom: DbSpace.x2 + 2),
                                                    child: _activityCard(c, a),
                                                  ))
                                              .toList(),
                                        ),
                            ),
                          ],
                        ),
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

  Widget _activityCard(DbColors c, SocialActivity a) {
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c.primarySubtle, borderRadius: DbRadius.rLg),
            child: Center(
              child: Text(a.icon ?? _defaultIcon(a.activityType), style: const TextStyle(fontSize: 22)),
            ),
          ),
          const SizedBox(width: DbSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: DbType.body.copyWith(color: c.text, height: 1.35),
                    children: [
                      TextSpan(text: a.username, style: const TextStyle(fontWeight: FontWeight.w800)),
                      const TextSpan(text: '  '),
                      TextSpan(text: a.title),
                    ],
                  ),
                ),
                if (a.subtitle != null && a.subtitle!.isNotEmpty) ...[
                  const SizedBox(height: DbSpace.x1),
                  Text(a.subtitle!, style: DbType.caption.copyWith(color: c.textMuted)),
                ],
                if (a.createdAt != null) ...[
                  const SizedBox(height: DbSpace.x1 + 2),
                  Text(_timeAgo(a.createdAt!), style: DbType.label.copyWith(color: c.textFaint, fontSize: 11)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _defaultIcon(String type) {
    switch (type) {
      case 'lesson_complete':
        return '🎓';
      case 'streak_milestone':
        return '🔥';
      case 'level_up':
        return '⬆️';
      case 'achievement_unlock':
        return '🎖️';
      case 'legendary_complete':
        return '🏆';
      case 'league_promotion':
        return '📈';
      default:
        return '✨';
    }
  }

  String _timeAgo(String iso) {
    try {
      final t = DateTime.parse(iso).toLocal();
      final diff = DateTime.now().difference(t);
      if (diff.inMinutes < 1) return context.t('auto.just_now');
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';
      return '${t.day}/${t.month}/${t.year}';
    } catch (_) {
      return '';
    }
  }
}
