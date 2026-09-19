import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/gamification_provider.dart';
import '../../providers/learning_provider.dart';
import '../../providers/payment_provider.dart';
import '../../core/payments/checkout.dart';
import '../../theme/daybook_theme.dart';
import '../../widgets/common/error_view.dart';
import '../../widgets/gamification/gamification_bar.dart';
import '../../widgets/learning/course_card.dart';
import '../../widgets/learning/daily_goal_widget.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lp = context.read<LearningProvider>();
      final gp = context.read<GamificationProvider>();
      lp.loadCourses();
      lp.loadProgress();
      lp.loadDailyGoal();
      gp.loadSummary();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);

    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: Consumer2<LearningProvider, GamificationProvider>(
          builder: (context, lp, gp, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;

                return RefreshIndicator(
                  onRefresh: () async {
                    await lp.loadCourses(force: true);
                    await lp.loadProgress(force: true);
                    await lp.loadDailyGoal();
                    await gp.loadSummary(force: true);
                  },
                  color: p.pine,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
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
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () => Navigator.pop(context),
                                  icon: Icon(Icons.arrow_back_rounded,
                                      color: p.ink),
                                  splashRadius: 22,
                                ),
                                const SizedBox(width: 4),
                                Text('LEARNING',
                                    style: DaybookText.dateLine(p.slate)),
                                const Spacer(),
                                IconButton(
                                  onPressed: () =>
                                      Navigator.pushNamed(context, '/quests'),
                                  icon:
                                      Icon(Icons.flag_outlined, color: p.slate),
                                  splashRadius: 22,
                                  tooltip: 'Quests',
                                ),
                                IconButton(
                                  onPressed: () => Navigator.pushNamed(
                                      context, '/achievements'),
                                  icon: Icon(Icons.emoji_events_outlined,
                                      color: p.slate),
                                  splashRadius: 22,
                                  tooltip: 'Achievements',
                                ),
                                IconButton(
                                  onPressed: () => Navigator.pushNamed(
                                      context, '/leaderboard'),
                                  icon: Icon(Icons.leaderboard_outlined,
                                      color: p.slate),
                                  splashRadius: 22,
                                  tooltip: 'Leaderboard',
                                ),
                                IconButton(
                                  onPressed: () => Navigator.pushNamed(
                                      context, '/gem-store'),
                                  icon: Icon(Icons.storefront_outlined,
                                      color: p.slate),
                                  splashRadius: 22,
                                  tooltip: 'Store',
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(daybookDateLine(),
                                style: DaybookText.dateLine(p.slate)),
                            const SizedBox(height: 10),
                            Text('Your learning',
                                style: DaybookText.sectionTitle(p.ink)),
                            const SizedBox(height: 6),
                            Text(
                              'Pick a course and keep the streak going.',
                              style: DaybookText.body(p.slate),
                            ),
                            const SizedBox(height: 20),
                            GamificationBar(
                              onHeartsTap: () =>
                                  Navigator.pushNamed(context, '/gem-store'),
                              onGemsTap: () =>
                                  Navigator.pushNamed(context, '/gem-store'),
                              onStreakTap: () =>
                                  Navigator.pushNamed(context, '/quests'),
                              onLevelTap: () =>
                                  Navigator.pushNamed(context, '/achievements'),
                            ),
                            const SizedBox(height: 16),
                            if (lp.dailyGoal != null)
                              DailyGoalWidget(goal: lp.dailyGoal!),
                            const SizedBox(height: 28),
                            Row(
                              children: [
                                Text('COURSES',
                                    style: DaybookText.dateLine(p.slate)),
                                const Spacer(),
                                Text(
                                  '${lp.courses.length}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: p.slate,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (lp.loadingCourses && lp.courses.isEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 60),
                                child: Center(
                                  child:
                                      CircularProgressIndicator(color: p.pine),
                                ),
                              )
                            else if (lp.courses.isEmpty)
                              ErrorView(
                                message: 'No courses yet.',
                                onRetry: () => lp.loadCourses(force: true),
                              )
                            else
                              ...lp.courses.map((course) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: CourseCard(
                                      course: course,
                                      onTap: () async {
                                        // Check access before opening
                                        final pay =
                                            context.read<PaymentProvider>();
                                        // Load once if not loaded yet
                                        if (!pay.loading &&
                                            pay.orders.isEmpty) {
                                          // Don't await — first tap may be fast, fall through on cached state
                                          pay.loadOrders();
                                        }
                                        final hasAccess = pay.orders.any(
                                          (o) =>
                                              o.courseId == course.id &&
                                              o.isPaid,
                                        );
                                        // Free courses skip this check — backend will
                                        // return has_access for open courses.
                                        if (!hasAccess) {
                                          final wantsBuy =
                                              await showDialog<bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              title: Text(course.name),
                                              content: const Text(
                                                  'This course requires a purchase to unlock.'),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(ctx, false),
                                                  child: const Text('Cancel'),
                                                ),
                                                FilledButton.icon(
                                                  icon: const Icon(
                                                      Icons.lock_open),
                                                  onPressed: () =>
                                                      Navigator.pop(ctx, true),
                                                  label: const Text('Unlock'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (wantsBuy == true &&
                                              context.mounted) {
                                            await startCourseCheckout(
                                              context,
                                              courseId: course.id,
                                            );
                                          }
                                          return;
                                        }
                                        if (!context.mounted) return;
                                        Navigator.pushNamed(
                                          context,
                                          '/units',
                                          arguments: {
                                            'courseId': course.id,
                                            'courseName': course.name,
                                          },
                                        );
                                      },
                                      onProgressTap: () => Navigator.pushNamed(
                                        context,
                                        '/progress',
                                        arguments: {
                                          'courseId': course.id,
                                          'courseName': course.name,
                                        },
                                      ),
                                    ),
                                  )),
                            const SizedBox(height: 24),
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
}
