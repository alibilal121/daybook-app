import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:provider/provider.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/db/db.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LearningProvider>().loadAchievements();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Achievements')),
      body: Consumer<LearningProvider>(
        builder: (context, lp, _) {
          final list = lp.achievements;

          return AnimatedSwitcher(
            duration: DbMotion.base,
            switchInCurve: DbMotion.easeOut,
            switchOutCurve: DbMotion.easeIn,
            child: list.isEmpty
                ? const Padding(
                    key: ValueKey('loading'),
                    padding: EdgeInsets.all(DbSpace.x5),
                    child: DbStatGridSkeleton(count: 4, height: 140),
                  )
                : _AchievementsBody(key: const ValueKey('loaded'), list: list),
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
              Text('Your badges', style: DbType.caption.copyWith(color: Colors.white.withValues(alpha: 0.75))),
              const SizedBox(height: DbSpace.x1),
              Text(
                '$unlocked / ${list.length} unlocked',
                style: DbType.display.copyWith(color: Colors.white, fontSize: 24),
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
                borderColor: locked ? c.border : c.warning.withValues(alpha: 0.4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Opacity(
                      opacity: locked ? 0.35 : 1.0,
                      child: Text(a.icon, style: const TextStyle(fontSize: 42)),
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
                      locked ? 'Locked' : 'Unlocked',
                      style: DbType.label.copyWith(
                        fontSize: 10,
                        color: locked ? c.textFaint : c.primary,
                      ),
                    ),
                    if (!locked && a.xpReward > 0) ...[
                      const SizedBox(height: DbSpace.x1),
                      Text(
                        '+${a.xpReward} XP',
                        style: DbType.label.copyWith(fontSize: 10, color: c.warning),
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
