import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/common/loading_indicator.dart';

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
      appBar: AppBar(
        title: const Text('Achievements'),
        backgroundColor: const Color(0xFF2B6E63),
        foregroundColor: Colors.white,
      ),
      body: Consumer<LearningProvider>(
        builder: (context, lp, _) {
          final list = lp.achievements;
          if (list.isEmpty) {
            return const LoadingIndicator(message: 'Loading achievements...');
          }

          final unlocked = list.where((a) => a.isUnlocked).length;

          return Column(
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                color: const Color(0xFF2B6E63),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your badges',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$unlocked / ${list.length} unlocked',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              // Grid
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final a = list[i];
                    final locked = !a.isUnlocked;
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: locked ? Colors.grey[100] : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: locked
                              ? Colors.grey[300]!
                              : const Color(0xFFFDCB6E).withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                        boxShadow: locked
                            ? null
                            : [
                                BoxShadow(
                                  color: const Color(0xFFFDCB6E)
                                      .withValues(alpha: 0.15),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Opacity(
                            opacity: locked ? 0.35 : 1.0,
                            child: Text(
                              a.icon,
                              style: const TextStyle(fontSize: 42),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            a.name,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: locked ? Colors.grey[500] : Colors.black87,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            locked ? 'Locked' : 'Unlocked',
                            style: TextStyle(
                              fontSize: 10,
                              color: locked
                                  ? Colors.grey[500]
                                  : const Color(0xFF2B6E63),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (!locked && a.xpReward > 0) ...[
                            const SizedBox(height: 4),
                            Text(
                              '+${a.xpReward} XP',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFFB87B00),
                                fontWeight: FontWeight.bold,
                              ),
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
        },
      ),
    );
  }
}
