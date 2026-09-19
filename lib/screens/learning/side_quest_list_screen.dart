import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/side_quest.dart';
import '../../providers/side_quest_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/empty_view.dart';
import '../../widgets/common/loading_view.dart';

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
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<SideQuestProvider>(
          builder: (context, sp, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 40 : 24,
                    vertical: wide ? 32 : 24,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _backButton(() => Navigator.pop(context)),
                              const SizedBox(width: 8),
                              Text('SIDE QUESTS',
                                  style: AppText.dateLine(p.slate)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(daybookDateLine(),
                              style: AppText.dateLine(p.slate)),
                          const SizedBox(height: 10),
                          Text('Side Quests',
                              style: AppText.sectionTitle(p.ink)),
                          const SizedBox(height: 6),
                          Text(
                            'Race the clock. Earn bonus XP.',
                            style: AppText.body(p.slate),
                          ),
                          const SizedBox(height: 24),
                          if (sp.loading && sp.quests.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 60),
                              child: LoadingView(message: 'Loading quests…'),
                            )
                          else if (sp.quests.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: EmptyView(
                                icon: '⚡',
                                title: 'No side quests yet',
                                message: 'New quests will appear soon.',
                              ),
                            )
                          else
                            ...sp.quests.map((q) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _QuestCard(
                                    quest: q,
                                    onTap: () async {
                                      await Navigator.pushNamed(
                                        context,
                                        '/side-quest',
                                        arguments: {'questId': q.id},
                                      );
                                      if (mounted) {
                                        sp.loadQuests(force: true);
                                      }
                                    },
                                  ),
                                )),
                          const SizedBox(height: 32),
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
}

class _QuestCard extends StatelessWidget {
  final SideQuest quest;
  final VoidCallback onTap;

  const _QuestCard({required this.quest, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = quest.completed ? AppColors.green : AppColors.rose;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            top: BorderSide(color: color, width: 2),
            left: BorderSide(color: color, width: 2),
            right: BorderSide(color: color, width: 2),
            bottom: BorderSide(color: color, width: 4),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  quest.icon,
                  style: const TextStyle(fontSize: 30),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          quest.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: AppColors.neutral700,
                          ),
                        ),
                      ),
                      if (quest.completed)
                        const Icon(Icons.check_circle_rounded,
                            color: AppColors.green, size: 20),
                    ],
                  ),
                  if (quest.description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      quest.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.neutral500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _badge(
                        Icons.timer_rounded,
                        '${quest.timeLimitSeconds}s',
                        AppColors.sky,
                      ),
                      const SizedBox(width: 8),
                      _badge(
                        Icons.quiz_outlined,
                        '${quest.exerciseCount} Q',
                        AppColors.violet,
                      ),
                      const SizedBox(width: 8),
                      _badge(
                        Icons.star_rounded,
                        '+${quest.xpReward} XP',
                        AppColors.amber,
                      ),
                    ],
                  ),
                  if (quest.attempts > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Best score: ${quest.bestScore} · ${quest.attempts} attempt${quest.attempts == 1 ? "" : "s"}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.neutral400,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color, size: 26),
          ],
        ),
      ),
    );
  }

  Widget _badge(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _backButton(VoidCallback onTap) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.neutral200, width: 2),
        ),
        child: const Icon(Icons.arrow_back_rounded,
            color: AppColors.neutral700, size: 22),
      ),
    ),
  );
}
