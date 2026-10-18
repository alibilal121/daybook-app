import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../providers/gamification_provider.dart';
import '../../providers/learning_provider.dart';
import '../../models/course.dart';
import '../../widgets/db/db.dart';
import '../../widgets/gamification/gamification_bar.dart';
import '../../widgets/learning/daily_goal_widget.dart';
import 'course_detail_screen.dart';
import 'services/course_download_manager.dart';
import '../../core/i18n/l10n.dart';
import '../../widgets/daybook_ui/day_skeletons.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key, this.browse = false});

  /// When true, always show the catalog — do not auto-open the user's
  /// last course. Mirrors React's `/learn?browse=1`.
  final bool browse;

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  // Guards the catalog from flashing before we know whether there's a
  // saved course to show instead (see build()).
  bool _hydrated = false;
  Set<String> _enrolledIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lp = context.read<LearningProvider>();
      final gp = context.read<GamificationProvider>();

      // Hydrate the persisted language + course choice from disk.
      await lp.hydratePersistedChoice();
      if (!mounted) return;
      setState(() => _hydrated = true);
      _loadSavedCourses();

      // The selected course still needs the learner's progress. Previously
      // this load was skipped whenever an enrolled course was restored, so
      // every lesson looked locked after a cold start or offline restart.
      lp.loadProgress();
      lp.loadDailyGoal();
      gp.loadSummary();

      // A saved course renders CourseDetailScreen embedded instead of the
      // catalog (see build()) — unless the user explicitly asked to browse
      // (tapped the globe) — so the catalog's own data only needs loading
      // when the catalog is actually what's showing.
      final String? savedId = lp.learningCourseId;
      if (!widget.browse &&
          savedId != null &&
          savedId.isNotEmpty &&
          savedId != 'school') {
        return;
      }

      lp.loadCourses();
    });
  }

  Future<void> _loadSavedCourses() async {
    try {
      final data =
          await context.read<LearningProvider>().savedCourseEnrollments();
      if (!mounted) return;
      final rows = data['enrolled'] as List? ?? [];
      setState(() => _enrolledIds = rows
          .whereType<Map>()
          .map((entry) => entry['course_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet());
    } catch (error) {
      debugPrint('Cannot read saved course list: $error');
    }
  }

  Future<void> _removeSavedCourse(dynamic course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.t('ui.remove_saved_course')),
        content: Text(context.t(
            'ui.remove_from_your_saved_list_your_learning_progress_will_be_kept',
            {'v0': (course.name).toString()})),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(context.t('adv.cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(context.t('common.remove'))),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final lp = context.read<LearningProvider>();
      await lp.api
          .delete('/enrollment/enroll/${Uri.encodeComponent(course.id)}');
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString('learning_course_for_${course.language}') ==
          course.id) {
        await prefs.remove('learning_course_for_${course.language}');
      }
      if (lp.learningCourseId == course.id) await lp.hydratePersistedChoice();
      if (!mounted) return;
      setState(() => _enrolledIds.remove(course.id));
      await _loadSavedCourses();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text(context.t('ui.could_not_remove_saved_course_try_again'))));
      }
    }
  }

  Future<void> _refresh() async {
    final lp = context.read<LearningProvider>();
    final gp = context.read<GamificationProvider>();
    await lp.loadCourses(force: true);
    await _loadSavedCourses();
    await lp.loadProgress(force: true);
    await lp.loadDailyGoal();
    await gp.loadSummary(force: true);
  }

  void _onCourseTap(dynamic course) {
    // School Curriculum is a catalog entry, not a language course.
    // It has grades/subjects/books rather than language learning units.
    // Sending it through CourseDetailScreen caused an empty lesson path.
    if (course.id == 'school') {
      Navigator.pushNamed(context, '/school');
      return;
    }
    Navigator.pushNamed(
      context,
      '/learn/course',
      arguments: {'courseId': course.id, 'courseName': course.name},
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Consumer2<LearningProvider, GamificationProvider>(
      builder: (context, lp, gp, _) {
        // Show the saved course's unit path in place of the catalog —
        // embedded, so the shell's app bar and floating bottom nav stay
        // put instead of this pushing a separate fullscreen route (which
        // would leave the bottom nav behind it). Matches the picker/
        // enrolled pattern already used for the School tab.
        final savedId = lp.learningCourseId;
        if (!widget.browse &&
            savedId != null &&
            savedId.isNotEmpty &&
            savedId != 'school') {
          return Column(children: [
            Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, '/learn/downloads'),
                  icon: const Icon(LucideIcons.downloadCloud, size: 18),
                  label: Text(context.t('auto.downloads')),
                )),
            Expanded(
                child: CourseDetailScreen(courseId: savedId, embedded: true)),
          ]);
        }
        if (!_hydrated) {
          return const CoursesSkeleton();
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;

            return RefreshIndicator(
              onRefresh: _refresh,
              color: c.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  wide ? DbSpace.x10 : DbSpace.x5,
                  wide ? DbSpace.x8 : DbSpace.x5,
                  wide ? DbSpace.x10 : DbSpace.x5,
                  wide ? DbSpace.x8 : DbSpace.x5 + kBottomNavReserve,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Gamification strip ──
                        AnimatedSwitcher(
                          duration: DbMotion.base,
                          switchInCurve: DbMotion.easeOut,
                          switchOutCurve: DbMotion.easeIn,
                          child: gp.loadingSummary && gp.summary == null
                              ? const DbGamificationBarSkeleton(
                                  key: ValueKey('loading'))
                              : GamificationBar(
                                  key: const ValueKey('loaded'),
                                  onHeartsTap: () => Navigator.pushNamed(
                                      context, '/gem-store'),
                                  onGemsTap: () => Navigator.pushNamed(
                                      context, '/gem-store'),
                                  onStreakTap: () =>
                                      Navigator.pushNamed(context, '/quests'),
                                  onLevelTap: () => Navigator.pushNamed(
                                      context, '/learn/achievements'),
                                ),
                        ),
                        // Hearts/gems/streak/level already deep-link from
                        // the bar above — leaderboard is the one gamification
                        // shortcut that doesn't, so it gets its own row.
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            DbButton(
                              label: context.t('auto.downloads'),
                              icon: LucideIcons.downloadCloud,
                              variant: DbButtonVariant.ghost,
                              size: DbButtonSize.sm,
                              onPressed: () => Navigator.pushNamed(
                                  context, '/learn/downloads'),
                            ),
                            DbButton(
                              label: context.t('leaderboard.title'),
                              icon: LucideIcons.barChart3,
                              variant: DbButtonVariant.ghost,
                              size: DbButtonSize.sm,
                              onPressed: () => Navigator.pushNamed(
                                  context, '/gamification/leaderboard'),
                            ),
                          ],
                        ),

                        // ── Daily goal ──
                        if (lp.dailyGoal != null) ...[
                          const SizedBox(height: DbSpace.x4),
                          DailyGoalWidget(goal: lp.dailyGoal!),
                        ],

                        // ── Courses heading ──
                        DbSectionHeader(
                          title: context.t('learn.courses'),
                          actionLabel: lp.courses.isEmpty
                              ? null
                              : '${lp.courses.length}',
                          onAction: null,
                        ),

                        // ── Courses list ──
                        AnimatedSwitcher(
                          duration: DbMotion.base,
                          switchInCurve: DbMotion.easeOut,
                          switchOutCurve: DbMotion.easeIn,
                          child: lp.loadingCourses && lp.courses.isEmpty
                              ? const CoursesSkeleton(
                                  key: ValueKey('loading'),
                                )
                              : lp.courses.isEmpty
                                  ? DbEmptyState(
                                      key: const ValueKey('empty'),
                                      icon: LucideIcons.graduationCap,
                                      title: context.t('learn.noCourses'),
                                      body: context.t(
                                          'auto.courses_you_enrol_in_will_appear_here'),
                                      actionLabel: context.t('auto.refresh'),
                                      onAction: () =>
                                          lp.loadCourses(force: true),
                                    )
                                  : Column(
                                      key: const ValueKey('loaded'),
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        for (final group in _groupedCourses(
                                                lp.courses, _enrolledIds)
                                            .entries) ...[
                                          Padding(
                                            padding: const EdgeInsetsDirectional
                                                .fromSTEB(3, 18, 3, 10),
                                            child: Row(children: [
                                              Text(
                                                  _courseLanguageFlag(
                                                      group.key),
                                                  style: const TextStyle(
                                                      fontSize: 22)),
                                              const SizedBox(width: 9),
                                              Expanded(
                                                  child: Text(group.key,
                                                      style: DbType.titleLg
                                                          .copyWith(
                                                              color: c.text,
                                                              fontSize: 16,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700))),
                                              Text('${group.value.length}',
                                                  style: DbType.caption
                                                      .copyWith(
                                                          color: c.textMuted)),
                                            ]),
                                          ),
                                          for (final course in group.value)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: DbSpace.x3),
                                              child: _CourseCard(
                                                course: course,
                                                isSaved: _enrolledIds
                                                    .contains(course.id),
                                                onRemove: _enrolledIds
                                                        .contains(course.id)
                                                    ? () => _removeSavedCourse(
                                                        course)
                                                    : null,
                                                onTap: () =>
                                                    _onCourseTap(course),
                                                onProgressTap: course.id ==
                                                        'school'
                                                    ? null
                                                    : () => Navigator.pushNamed(
                                                            context,
                                                            '/progress',
                                                            arguments: {
                                                              'courseId':
                                                                  course.id,
                                                              'courseName':
                                                                  course.name,
                                                            }),
                                              ),
                                            ),
                                        ],
                                      ],
                                    ),
                        ),

                        const SizedBox(height: DbSpace.x6),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Course card
// ═══════════════════════════════════════════════════════════════════
const _courseLanguageFlags = <String, String>{
  'English': '🇬🇧',
  'Chinese': '🇨🇳',
  'Mandarin': '🇨🇳',
  'Spanish': '🇪🇸',
  'French': '🇫🇷',
  'German': '🇩🇪',
  'Italian': '🇮🇹',
  'Japanese': '🇯🇵',
  'Korean': '🇰🇷',
  'Arabic': '🇸🇦',
  'Turkish': '🇹🇷',
  'Russian': '🇷🇺',
  'Portuguese': '🇵🇹',
  'Hindi': '🇮🇳',
};
String _courseLanguageFlag(String language) =>
    _courseLanguageFlags[language] ?? '🌐';

/// Saved courses lead within their language. Keep the language groups stable
/// so opening or closing the catalog never shuffles the learner's choices.
Map<String, List<Course>> _groupedCourses(
    List<Course> courses, Set<String> savedIds) {
  final groups = <String, List<Course>>{};
  for (final course in courses) {
    groups.putIfAbsent(course.language, () => []).add(course);
  }
  for (final entries in groups.values) {
    entries.sort((a, b) {
      final bySaved = (savedIds.contains(b.id) ? 1 : 0)
          .compareTo(savedIds.contains(a.id) ? 1 : 0);
      return bySaved != 0 ? bySaved : a.name.compareTo(b.name);
    });
  }
  return Map.fromEntries(
      groups.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.onTap,
    this.isSaved = false,
    this.onProgressTap,
    this.onRemove,
  });

  final Course course;
  final VoidCallback onTap;
  final bool isSaved;
  final VoidCallback? onProgressTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      onTap: onTap,
      radius: DbRadius.xl,
      color: c.surface,
      borderColor: isSaved ? c.primary.withValues(alpha: 0.32) : c.border,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: c.primarySubtle, borderRadius: DbRadius.rLg),
            child: Text(course.icon,
                style: const TextStyle(fontSize: 24, height: 1.0)),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(course.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.titleLg.copyWith(
                      color: c.text,
                      fontSize: 14,
                      height: 1.26,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(course.level,
                        style: DbType.caption.copyWith(color: c.textMuted)),
                    if (isSaved)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const EryduArt('check', size: 20, fallback: '✅'),
                        const SizedBox(width: 4),
                        Text(context.t('auto.saved'),
                            style: DbType.caption.copyWith(color: c.success)),
                      ]),
                  ]),
            ],
          )),
          Icon(LucideIcons.chevronRight, size: 18, color: c.textFaint),
        ]),
        if (course.description.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(course.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DbType.caption.copyWith(color: c.textMuted)),
        ],
        if (course.unitCount != null || course.id == 'school') ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(LucideIcons.bookOpen, size: 14, color: c.textMuted),
              const SizedBox(width: 6),
              Text(
                course.id == 'school'
                    ? (Localizations.localeOf(context).languageCode == 'ar'
                        ? 'الكتب والمواد'
                        : 'Books & subjects')
                    : context.t(
                        'learn.unitsCount', {'n': course.unitCount.toString()}),
                style: DbType.caption.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Divider(height: 1, color: c.border.withValues(alpha: 0.55)),
        Wrap(spacing: 0, runSpacing: 0, children: [
          if (course.id != 'school')
            TextButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await context
                      .read<CourseDownloadManager>()
                      .enqueueCourse(course.id);
                  if (!context.mounted) return;
                  messenger.showSnackBar(SnackBar(
                      content: Text(context.t(
                          'ui.preparing_for_offline_use_track_progress_in_downloads',
                          {'v0': (course.name).toString()}))));
                } catch (error) {
                  if (!context.mounted) return;
                  messenger.showSnackBar(SnackBar(
                      content: Text(context.t(
                          'ui.offline_downloads_require_pro_or_a_purchased_course_please_check_you'))));
                }
              },
              icon: Icon(LucideIcons.downloadCloud, size: 16, color: c.primary),
              label: Text(context.t('nav.offline'),
                  style: TextStyle(color: c.primary, fontSize: 12)),
            ),
          if (onProgressTap != null)
            TextButton.icon(
              onPressed: onProgressTap,
              icon: Icon(LucideIcons.barChart3, size: 16, color: c.textMuted),
              label: Text(context.t('adv.progress'),
                  style: TextStyle(color: c.textMuted, fontSize: 12)),
            ),
          if (onRemove != null)
            TextButton.icon(
              onPressed: onRemove,
              icon: Icon(LucideIcons.trash2, size: 15, color: c.textMuted),
              label: Text(context.t('common.remove'),
                  style: TextStyle(color: c.textMuted, fontSize: 12)),
            ),
        ]),
      ]),
    );
  }
}
