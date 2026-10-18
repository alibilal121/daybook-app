import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/db/db.dart';
import '../../core/i18n/l10n.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  // `LearningProvider.loadAchievements()` swallows its own errors, so it
  // never rethrows — we track our own loading flag by awaiting the future
  // rather than relying on the list staying empty (which would otherwise
  // look identical to "still loading" forever after a failed request).
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    await context.read<LearningProvider>().loadAchievements();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('learn.achievements'))),
      body: Consumer<LearningProvider>(
        builder: (context, lp, _) {
          final list = lp.achievements;

          Widget child;
          if (_loading && list.isEmpty) {
            child = const Padding(
              key: ValueKey('loading'),
              padding: EdgeInsets.all(DbSpace.x5),
              child: DbStatGridSkeleton(count: 4, height: 140),
            );
          } else if (list.isEmpty) {
            child = DbEmptyState(
              key: const ValueKey('empty'),
              icon: LucideIcons.trophy,
              title: context.t('auto.no_achievements_yet'),
              body: context.t('auto.keep_learning_to_unlock_badges'),
              actionLabel: context.t('common.retry'),
              onAction: _load,
            );
          } else {
            child =
                _AchievementsBody(key: const ValueKey('loaded'), list: list);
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

class _AchievementsBody extends StatelessWidget {
  const _AchievementsBody({super.key, required this.list});
  final List<dynamic> list;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final unlocked = list.where((a) => a.isUnlocked).length;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(DbSpace.x5),
          color: c.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('dashboard.yourBadges'),
                  style: DbType.caption
                      .copyWith(color: Colors.white.withValues(alpha: 0.75))),
              const SizedBox(height: DbSpace.x1),
              Text(
                context.t('ui.unlocked_b185de', {'v0': (unlocked).toString(), 'v1': (list.length).toString()}),
                style:
                    DbType.display.copyWith(color: Colors.white, fontSize: 24),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(DbSpace.x4),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: DbSpace.x3,
              crossAxisSpacing: DbSpace.x3,
              childAspectRatio: 0.95,
            ),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final a = list[i];
              final locked = !a.isUnlocked;
              return DbCard(
                padding: const EdgeInsets.all(DbSpace.x3 + 2),
                color: locked ? c.surfaceAlt : c.surface,
                borderColor:
                    locked ? c.border : c.warning.withValues(alpha: 0.4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Opacity(
                      opacity: locked ? 0.35 : 1.0,
                      child: EryduBadgeIcon(a.icon, size: 66),
                    ),
                    const SizedBox(height: DbSpace.x2),
                    Text(
                      a.name,
                      textAlign: TextAlign.center,
                      style: DbType.title.copyWith(
                        fontSize: 13,
                        color: locked ? c.textFaint : c.text,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: DbSpace.x1),
                    Text(
                      locked
                          ? context.t('learn.locked')
                          : context.t('auto.unlocked'),
                      style: DbType.label.copyWith(
                        fontSize: 10,
                        color: locked ? c.textFaint : c.primary,
                      ),
                    ),
                    if (!locked && a.xpReward > 0) ...[
                      const SizedBox(height: DbSpace.x1),
                      Text(
                        context.t('ui.xp', {'v0': (a.xpReward).toString()}),
                        style: DbType.label
                            .copyWith(fontSize: 10, color: c.warning),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
