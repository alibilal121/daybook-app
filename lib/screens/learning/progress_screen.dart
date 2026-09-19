import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../widgets/learning/xp_badge.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({
    super.key,
    required this.courseId,
    required this.courseName,
  });
  final String courseId;
  final String courseName;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lp = context.read<LearningProvider>();
      await lp.loadProgress(force: true);
      await lp.loadUnits(widget.courseId, force: true);
      for (final u in lp.unitsFor(widget.courseId)) {
        await lp.loadLessons(u.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.courseName),
        backgroundColor: const Color(0xFF2B6E63),
        foregroundColor: Colors.white,
      ),
      body: Consumer<LearningProvider>(
        builder: (context, lp, _) {
          if (lp.loadingProgress && lp.progress == null) {
            return const LoadingIndicator(message: 'Loading progress...');
          }

          final units = lp.unitsFor(widget.courseId);
          final progress = lp.progress;

          if (units.isEmpty) {
            return const Center(child: Text('No units yet.'));
          }

          // Count completed lessons
          int totalLessons = 0;
          int completedLessons = 0;
          for (final u in units) {
            final lessons = lp.lessonsFor(u.id);
            totalLessons += lessons.length;
            for (final l in lessons) {
              if (lp.isLessonCompleted(l.id)) completedLessons++;
            }
          }
          final pct =
              totalLessons > 0 ? (completedLessons / totalLessons) : 0.0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2B6E63), Color(0xFF5AAE9E)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Course Progress',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(pct * 100).round()}% complete',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 8,
                          backgroundColor: Colors.white24,
                          valueColor:
                              const AlwaysStoppedAnimation(Colors.white),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '$completedLessons of $totalLessons lessons done',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                      if (progress != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            XPBadge(xp: progress.totalXp, small: true),
                            const SizedBox(width: 8),
                            if (progress.streak > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '🔥 ${progress.streak}',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Units',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                // Units list
                ...units.map((u) {
                  final lessons = lp.lessonsFor(u.id);
                  final done =
                      lessons.where((l) => lp.isLessonCompleted(l.id)).length;
                  final unitPct =
                      lessons.isNotEmpty ? done / lessons.length : 0.0;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: unitPct >= 1.0
                                ? Colors.green.withValues(alpha: 0.15)
                                : const Color(0xFF2B6E63)
                                    .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              unitPct >= 1.0 ? '✅' : '📖',
                              style: const TextStyle(fontSize: 20),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                u.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$done / ${lessons.length} lessons',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey[600]),
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: unitPct,
                                  minHeight: 5,
                                  backgroundColor: Colors.grey[200],
                                  valueColor: AlwaysStoppedAnimation(
                                    unitPct >= 1.0
                                        ? Colors.green
                                        : const Color(0xFF2B6E63),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}
