import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/learning_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/duo_button.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/learning/lesson_card.dart';

class LessonsScreen extends StatefulWidget {
  final String unitId;
  final String? unitTitle;

  const LessonsScreen({
    super.key,
    required this.unitId,
    this.unitTitle,
  });

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lp = context.read<LearningProvider>();
      await lp.loadLessons(widget.unitId, force: true);
      await lp.loadProgress();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<LearningProvider>(
          builder: (context, lp, _) {
            final lessons = lp.lessonsFor(widget.unitId);
            final completedCount =
                lessons.where((l) => lp.isLessonCompleted(l.id)).length;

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
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Top bar with BACK button ──
                          Row(
                            children: [
                              _BackButton(
                                onTap: () => Navigator.of(context).maybePop(),
                              ),
                              const SizedBox(width: 8),
                              Text('UNIT', style: AppText.dateLine(p.slate)),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Masthead
                          Text(daybookDateLine(),
                              style: AppText.dateLine(p.slate)),
                          const SizedBox(height: 10),
                          Text(
                            widget.unitTitle ?? 'Lessons',
                            style: AppText.sectionTitle(p.ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            lessons.isEmpty
                                ? 'Loading…'
                                : '$completedCount of ${lessons.length} lessons complete',
                            style: AppText.body(p.slate),
                          ),

                          const SizedBox(height: 16),

                          // Progress bar
                          if (lessons.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: LinearProgressIndicator(
                                value: lessons.isEmpty
                                    ? 0
                                    : completedCount / lessons.length,
                                minHeight: 10,
                                backgroundColor: AppColors.neutral200,
                                valueColor: const AlwaysStoppedAnimation(
                                    AppColors.green),
                              ),
                            ),

                          const SizedBox(height: 28),

                          Text('LESSONS', style: AppText.dateLine(p.slate)),
                          const SizedBox(height: 14),

                          if (lessons.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 60),
                              child: LoadingView(message: 'Loading lessons…'),
                            )
                          else
                            ...lessons.map((lesson) {
                              final isDone = lp.isLessonCompleted(lesson.id);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: LessonCard(
                                  lesson: lesson,
                                  completed: isDone,
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    '/exercise',
                                    arguments: {
                                      'lessonId': lesson.id,
                                      'lessonTitle': lesson.title,
                                      'unitTitle': widget.unitTitle,
                                    },
                                  ),
                                ),
                              );
                            }),

                          const SizedBox(height: 24),

                          // Back to learn button
                          if (lessons.isNotEmpty)
                            DuoButton(
                              label: 'Back to learn',
                              onPressed: () => Navigator.pushReplacementNamed(
                                context,
                                '/learn',
                              ),
                              variant: DuoButtonVariant.secondary,
                              size: DuoButtonSize.lg,
                              fullWidth: true,
                            ),

                          const SizedBox(height: 24),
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

// ── Duolingo-style back button ────────────────────
class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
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
            border: Border(
              top: BorderSide(color: AppColors.neutral200, width: 2),
              left: BorderSide(color: AppColors.neutral200, width: 2),
              right: BorderSide(color: AppColors.neutral200, width: 2),
              bottom: BorderSide(color: AppColors.neutral200, width: 4),
            ),
          ),
          child: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.neutral700,
            size: 22,
          ),
        ),
      ),
    );
  }
}
